import subprocess
import sys
import threading
import time

FLUTTER = r"C:\dev\flutter\bin\flutter.bat"
DEVICE = "RMX3760"


def main() -> int:
    cmd = [
        FLUTTER,
        "attach",
        "-d",
        DEVICE,
    ]
    proc = subprocess.Popen(
        cmd,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
        cwd=r"c:\dev\projects\bandar_project",
    )

    ready = threading.Event()
    done = threading.Event()
    lines: list[str] = []

    def reader() -> None:
        assert proc.stdout is not None
        for line in proc.stdout:
            text = line.rstrip()
            lines.append(text)
            print(text, flush=True)
            lower = text.lower()
            if (
                "flutter run key commands" in lower
                or "successfully connected" in lower
                or "waiting for a connection from flutter" in lower
                or "a dart vm service" in lower
            ):
                ready.set()
            if "reloaded" in lower or "reload already in progress" in lower:
                done.set()

    thread = threading.Thread(target=reader, daemon=True)
    thread.start()

    if not ready.wait(timeout=60):
        print("ATTACH_TIMEOUT", flush=True)
        # Still try reload in case prompts are ready.
    else:
        # Give attach a moment to accept stdin commands.
        time.sleep(1.5)

    if proc.stdin is None:
        print("NO_STDIN", flush=True)
        proc.kill()
        return 1

    proc.stdin.write("r\n")
    proc.stdin.flush()
    print("SENT_HOT_RELOAD", flush=True)

    done.wait(timeout=45)
    time.sleep(1)
    try:
        proc.stdin.write("q\n")
        proc.stdin.flush()
    except Exception:
        pass
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        proc.kill()

    joined = "\n".join(lines).lower()
    if "reloaded" in joined:
        print("HOT_RELOAD_OK", flush=True)
        return 0
    print("HOT_RELOAD_UNCERTAIN", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
