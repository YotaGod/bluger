def parse_csv_row(line: str) -> dict:
    parts = [p.strip() for p in line.split(",")]
    # Intentional bug: assumes optional 3rd column (role) is always present
    return {
        "name": parts[0],
        "email": parts[1],
        "role": parts[2],
    }
