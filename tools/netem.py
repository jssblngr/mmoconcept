#!/usr/bin/env python3
"""Loopback UDP proxy that adds latency, jitter and loss in both directions.

    python3 tools/netem.py LISTEN_PORT SERVER_PORT [delay_ms] [jitter_ms] [loss]

delay_ms is one way, so 40 gives about 80 ms round trip. jitter_ms adds a
uniform random extra delay, which also reorders packets. loss is a fraction
(0.02 drops two percent). Each client address gets its own upstream socket,
so the server sees separate peers. Test use only: binds 127.0.0.1.
Prints a summary line on exit (Ctrl+C or SIGTERM).
"""
import heapq
import random
import select
import signal
import socket
import sys
import time


def main():
    listen_port = int(sys.argv[1])
    server = ("127.0.0.1", int(sys.argv[2]))
    delay = float(sys.argv[3]) / 1000 if len(sys.argv) > 3 else 0.0
    jitter = float(sys.argv[4]) / 1000 if len(sys.argv) > 4 else 0.0
    loss = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0
    rng = random.Random(1234)

    front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    front.bind(("127.0.0.1", listen_port))
    front.setblocking(False)
    upstream = {}   # client address -> socket toward the server
    owners = {}     # upstream socket -> client address
    queue = []      # (due, serial, socket, payload, destination)
    serial = 0
    stats = {"sent": 0, "dropped": 0, "bytes": 0}
    running = [True]

    def stop(*_):
        running[0] = False

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    def schedule(sock, payload, destination):
        nonlocal serial
        if rng.random() < loss:
            stats["dropped"] += 1
            return
        serial += 1
        due = time.monotonic() + delay + rng.random() * jitter
        heapq.heappush(queue, (due, serial, sock, payload, destination))

    print("netem %d -> %d delay %.0f ms jitter %.0f ms loss %.1f%%" % (
        listen_port, server[1], delay * 1000, jitter * 1000, loss * 100), flush=True)
    while running[0]:
        timeout = 0.05
        if queue:
            timeout = max(0.0, min(timeout, queue[0][0] - time.monotonic()))
        readable, _, _ = select.select([front] + list(owners), [], [], timeout)
        for sock in readable:
            try:
                payload, source = sock.recvfrom(65535)
            except OSError:
                continue
            if sock is front:
                up = upstream.get(source)
                if up is None:
                    up = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                    up.bind(("127.0.0.1", 0))
                    up.setblocking(False)
                    upstream[source] = up
                    owners[up] = source
                schedule(up, payload, server)
            else:
                schedule(front, payload, owners[sock])
        now = time.monotonic()
        while queue and queue[0][0] <= now:
            _, _, sock, payload, destination = heapq.heappop(queue)
            try:
                sock.sendto(payload, destination)
                stats["sent"] += 1
                stats["bytes"] += len(payload)
            except OSError:
                pass
    print("netem forwarded %d packets, %d bytes, dropped %d" % (
        stats["sent"], stats["bytes"], stats["dropped"]), flush=True)


if __name__ == "__main__":
    main()
