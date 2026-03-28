from pathlib import Path
import datetime as dt

UPLOAD_PATH="/uploads"

def main():
    try:
        with open("targets.txt") as fin:
            count = 0
            for line in fin.readlines():
                try:
                    # Remove trailing \n
                    line = line[:-1]
                    # Get only the attachment name and the direct parent folder it belongs to.
                    subpath = line.split('/')[-2:]
                    filepath = Path(UPLOAD_PATH)
                    filepath.resolve(strict=True)
                    filepath = filepath.joinpath(*subpath)
                    if filepath.exists():
                        filepath.unlink(missing_ok=True)
                        count += 1
                except OSError as e:
                    print(e)
    except FileNotFoundError:
        print("FATAL: targets.txt not found")
        return

    print("================================")
    print(f"Successfully cleaned up {count} files on {dt.datetime.now()}")
    print("================================")

if __name__ == "__main__":
    main()
