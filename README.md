# API Stress Tester (Parallel)

A simple, lightweight bash script for stress testing API endpoints using parallel workers. It provides real-time statistics and logs every request's outcome.

## Features

- **Parallelism**: Run multiple workers concurrently to simulate high load.
- **Real-time Dashboard**: Live view of total requests, successful responses, connection errors, and average response time.
- **Logging**: Separate logs for successful requests (`api_success.log`) and failed ones (`api_errors.log`).
- **Configurable**: Set the target URL, number of workers, and interval between requests.
- **Graceful Termination**: Handles `SIGINT` (Ctrl+C) and `SIGTERM` to clean up background processes and temporary files.

## Prerequisites

- `bash`
- `curl`
- `awk` (for floating-point calculations)

## Usage

1. **Clone or download** the script.
2. **Make it executable**:
   ```bash
   chmod +x api_stress_parallel.sh
   ```
3. **Run the script**:
   ```bash
   ./api_stress_parallel.sh <URL> [WORKERS] [INTERVAL]
   ```

### Parameters

- `URL` (Required): The API endpoint to test (e.g., `https://api.example.com/health`).
- `WORKERS` (Optional): Number of parallel worker processes. Default: `5`.
- `INTERVAL` (Optional): Time to sleep between requests in each worker (in seconds, e.g., `0.1`). Default: `0`.

### Examples

**Basic test with default settings (5 workers):**
```bash
./api_stress_parallel.sh https://example.com/api
```

**Heavy load with 20 workers and no interval:**
```bash
./api_stress_parallel.sh https://example.com/api 20 0
```

**Light load with 2 workers and 1-second interval:**
```bash
./api_stress_parallel.sh https://example.com/api 2 1
```

## Dashboard Output

The script clears the terminal and shows a live update:

```text
Endpoint: https://example.com/api
Workers:  5
-----------------------------
Total requests:        1542
Successful responses:  1538
Connection errors:     4
Conn. error percent:   0.26 %
Average response time: 0.142 s

Success log: api_success.log
Error log:   api_errors.log
```

## Logs

- **`api_success.log`**: Records timestamp, HTTP status code, and response time for each successful request.
- **`api_errors.log`**: Records timestamp, error details (curl exit code or HTTP error status), and response time for failed requests.

Each time you run the script, a `---- START <timestamp> ----` line is added to both logs.

## License

This project is open-source and available under the MIT License. Use it responsibly and only on endpoints you own or have permission to test.
