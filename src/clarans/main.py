# Import from elsewhere in the package: absolute (always starts with the package name).
from clarans.config import APP_NAME


def main() -> None:
    print(f"Starting {APP_NAME}...")
