# Import from elsewhere in the package: absolute (always starts with the package name).
from clarans.config import APP_NAME, DEFAULT_NAME
from clarans.services.greeter import greet


def main() -> None:
    print(f"Starting {APP_NAME}...")
    print(greet(DEFAULT_NAME))
