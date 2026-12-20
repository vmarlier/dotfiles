"""Run upstream with a coherent, disposable reader for bind-mounted SQLite WALs."""

from pathlib import Path
import shutil
import sqlite3
import tempfile

import parser as sources
import dashboard


class SnapshotConnection(sqlite3.Connection):
    def close(self):
        try:
            super().close()
        finally:
            directory = getattr(self, "snapshot_directory", None)
            if directory is not None:
                shutil.rmtree(directory)
                self.snapshot_directory = None


def signature(path):
    try:
        stat = path.stat()
    except FileNotFoundError:
        return None
    return stat.st_ino, stat.st_size, stat.st_mtime_ns


upstream_open = sources._open_ro_sqlite


def open_snapshot(path):
    # Leave unrelated SQLite readers unchanged. No source SHM is copied: SQLite
    # rebuilds the WAL index in our writable temporary directory instead.
    if path not in sources.OPENCODE_DBS:
        return upstream_open(path)
    source = Path(path)
    wal = Path(path + "-wal")
    for _ in range(3):
        directory = Path(tempfile.mkdtemp(prefix="opencode-snapshot-"))
        try:
            before = signature(source), signature(wal)
            target = directory / "opencode.db"
            shutil.copyfile(source, target)
            if before[1] is not None:
                shutil.copyfile(wal, directory / "opencode.db-wal")
            if before != (signature(source), signature(wal)):
                shutil.rmtree(directory)
                continue
            connection = sqlite3.connect(target.as_uri() + "?mode=ro", uri=True,
                                         factory=SnapshotConnection)
            connection.snapshot_directory = directory
            try:
                connection.execute("SELECT count(*) FROM sqlite_master").fetchone()
            except Exception:
                connection.close()
                raise
            return connection
        except Exception:
            if directory.exists():
                shutil.rmtree(directory)
            raise
    # Upstream retains the last valid ledger entry on parser failure and retries
    # later. Never silently substitute the main DB while ignoring its live WAL.
    raise OSError("OpenCode database changed during snapshot; retry on next refresh")


if __name__ == "__main__":
    sources._open_ro_sqlite = open_snapshot
    dashboard.main()
