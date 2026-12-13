import json
import urllib.error
import urllib.parse
import urllib.request
import ipaddress

MAGENTA = "\033[1;35m"
CYAN = "\033[1;36m"
GREEN = "\033[1;32m"
YELLOW = "\033[1;33m"
RED = "\033[1;31m"
RESET = "\033[0m"

API_FIELDS = (
    "status,message,country,countryCode,region,regionName,city,zip,"
    "lat,lon,timezone,isp,org,as,query"
)


def trace_ip(ip=None):
    """Look up public IP network/geolocation details using ip-api.com."""
    if ip:
        try:
            parsed = ipaddress.ip_address(ip)
            if not parsed.is_global:
                print(RED + "[!] Enter a globally routable public IP address." + RESET)
                return
        except ValueError:
            print(RED + "[!] Invalid IP address." + RESET)
            return

    target = urllib.parse.quote(ip) if ip else ""
    url = f"http://ip-api.com/json/{target}?fields={API_FIELDS}"
    request = urllib.request.Request(url, headers={"User-Agent": "N-TRACE/1.0"})
    print(CYAN + "\n[+] Looking up IP information..." + RESET)
    try:
        with urllib.request.urlopen(request, timeout=12) as response:
            data = json.loads(response.read().decode("utf-8"))
        if data.get("status") != "success":
            print(RED + "[!] Lookup failed: " + str(data.get("message", "Unknown error")) + RESET)
            return

        fields = [
            ("Status", data.get("status")),
            ("Country", data.get("country")),
            ("CountryCode", data.get("countryCode")),
            ("Region", data.get("region")),
            ("RegionName", data.get("regionName")),
            ("City", data.get("city")),
            ("Zip", data.get("zip")),
            ("Lat", data.get("lat")),
            ("Lon", data.get("lon")),
            ("Timezone", data.get("timezone")),
            ("ISP", data.get("isp")),
            ("Org", data.get("org")),
            ("As", data.get("as")),
            ("Query", data.get("query")),
        ]

        print(MAGENTA + "\n==========================================" + RESET)
        print(f"{CYAN}        IP INFORMATION LOOKUP{RESET}")
        print(MAGENTA + "==========================================" + RESET)
        for key, value in fields:
            display = value if value not in (None, "") else "-"
            print(f"{YELLOW}{key:13}{RESET}: {GREEN}{display}{RESET}")
        print(MAGENTA + "==========================================" + RESET)
        print(CYAN + "[i] IP geolocation is approximate, not an exact street address." + RESET)
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
        print(RED + "[!] Network/lookup error: " + str(exc) + RESET)
