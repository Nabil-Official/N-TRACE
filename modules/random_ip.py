import ipaddress
import random

MAX_COUNT = 50


def generate_ip():
    """Generate a single random globally routable IPv4 address."""
    while True:
        value = random.randint(1, (1 << 32) - 1)
        address = ipaddress.IPv4Address(value)
        if address.is_global:
            return str(address)


def generate_many(count):
    """Generate `count` random globally routable IPv4 addresses (capped at MAX_COUNT)."""
    count = max(1, min(int(count), MAX_COUNT))
    seen = set()
    while len(seen) < count:
        seen.add(generate_ip())
    return list(seen)
