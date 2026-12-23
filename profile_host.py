#!/usr/bin/env python3

import argparse
from collections import Counter, defaultdict
from datetime import datetime, timezone
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import time


ROOT = Path(__file__).resolve().parent
HOST_TIMEOUT = 90


def launch(tab: str, output: Path, log: Path) -> subprocess.Popen:
    env = {**os.environ, "UGUI_PROFILE_TAB": tab, "UGUI_PROFILE_OUTPUT": str(output)}
    if sys.platform.startswith("linux") and env.get("WAYLAND_DISPLAY"):
        env.setdefault("SDL_VIDEODRIVER", "offscreen")
    with log.open("w", encoding="utf-8") as stream:
        return subprocess.Popen(
            ["love", "host"], cwd=ROOT, env=env, stdout=stream, stderr=subprocess.STDOUT
        )


def wait_for_host(process: subprocess.Popen, tab: str, log: Path, deadline: float) -> None:
    try:
        exit_code = process.wait(timeout=max(0, deadline - time.monotonic()))
    except subprocess.TimeoutExpired as error:
        raise RuntimeError(f"LÖVE host timed out for {tab}\n{log.read_text(errors='replace')}") from error
    if exit_code:
        raise RuntimeError(f"LÖVE host exited with code {exit_code} for {tab}\n{log.read_text(errors='replace')}")


def read_profile(path: Path) -> tuple[float, dict[str, float]]:
    header, *rows = path.read_text(encoding="utf-8").splitlines()
    elapsed = float(header)
    sample_counts: Counter[str] = Counter()
    for row in rows:
        samples, name = row.split("\t", 1)
        sample_counts[name] += int(samples)
    total_samples = sum(sample_counts.values())
    if not total_samples:
        raise RuntimeError(f"The profiler captured no samples for {path.stem}.")
    ms_per_sample = elapsed * 1000 / total_samples
    return elapsed, {name: count * ms_per_sample for name, count in sample_counts.items()}


def write_report(profiles: dict[str, tuple[float, dict[str, float]]]) -> None:
    combined: dict[str, float] = defaultdict(float)
    for _, profile in profiles.values():
        for name, duration in profile.items():
            combined[name] += duration
    lines = [datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")]
    for title, (elapsed, profile) in [("All profiled tabs", (None, combined)), *profiles.items()]:
        total = sum(profile.values())
        lines.extend(["", f"## {title}", ""])
        if elapsed is not None:
            lines.extend([f"Sampling window: {elapsed:.2f} s.", ""])
        lines.extend([
            "| Function or VM state | Self time (ms) | Share |",
            "| --- | ---: | ---: |",
        ])
        for name, duration in sorted(profile.items(), key=lambda entry: (-entry[1], entry[0])):
            escaped_name = name.replace("|", r"\|")
            lines.append(f"| `{escaped_name}` | {duration:.1f} | {duration / total:.1%} |")
    (ROOT / "PERF.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Profile the LÖVE demo, one parallel process per tab.")
    parser.add_argument("--tabs", nargs="+", help="Profile only the given tab names. Defaults to all tabs.")
    requested_tabs = parser.parse_args().tabs
    subprocess.run([sys.executable, "build.py"], cwd=ROOT, check=True)

    with TemporaryDirectory(prefix="ugui-profile-") as directory:
        work = Path(directory)
        tab_list, list_log = work / "tabs.txt", work / "tabs.log"
        processes = []
        try:
            discovery = launch("--list", tab_list, list_log)
            processes.append(discovery)
            wait_for_host(discovery, "tab discovery", list_log, time.monotonic() + HOST_TIMEOUT)
            available_tabs = tab_list.read_text(encoding="utf-8").splitlines()
            tabs = list(dict.fromkeys(requested_tabs or available_tabs))
            unknown = [tab for tab in tabs if tab not in available_tabs]
            if unknown:
                parser.error(f"unknown tabs: {', '.join(unknown)}. Available: {', '.join(available_tabs)}")
            if not tabs:
                raise RuntimeError("The demo registered no tabs.")

            print(f"Profiling {len(tabs)} tabs in parallel: {', '.join(tabs)}", flush=True)
            jobs = []
            deadline = time.monotonic() + HOST_TIMEOUT
            for index, tab in enumerate(tabs, start=1):
                output, log = work / f"{index}.tsv", work / f"{index}.log"
                process = launch(tab, output, log)
                processes.append(process)
                jobs.append((tab, process, output, log))

            profiles = {}
            for tab, process, output, log in jobs:
                wait_for_host(process, tab, log, deadline)
                if not output.is_file():
                    raise RuntimeError(f"Missing profile for {tab}\n{log.read_text(errors='replace')}")
                profiles[tab] = read_profile(output)
            write_report(profiles)
            print(f"Wrote {ROOT / 'PERF.md'}")
        finally:
            for process in processes:
                if process.poll() is None:
                    process.kill()
                process.wait()


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
