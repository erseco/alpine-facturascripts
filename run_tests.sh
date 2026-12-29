#!/usr/bin/env sh
set -e
apk --no-cache add curl

# Check that the applications are available
for app in app app-sqlite; do
    echo "Waiting for $app to be ready"
    while ! nc -w 1 "$app" 8080; do
        # Show some progress
        echo -n '.';
        sleep 1;
    done
    echo "$app is ready"
done
# Give them another 3 seconds.
sleep 3;

jar=$(mktemp)

for app in app app-sqlite; do
    curl --silent --fail "http://$app:8080/login" | grep -i 'facturascripts'

    # Only a login with the right password goes to the dashboard
    rm -f "$jar"
    token=$(curl -s -c "$jar" "http://$app:8080/login" | sed -n 's/.*name="multireqtoken" value="\([^"]*\)".*/\1/p' | head -n 1)
    location=$(curl -s -b "$jar" -c "$jar" -o /dev/null -w '%{http_code} %{redirect_url}' \
        --data-urlencode "action=login" --data-urlencode "multireqtoken=$token" \
        --data-urlencode "fsNick=admin" --data-urlencode "fsPassword=Admin1234" "http://$app:8080/login")
    case "$location" in
        "302 "*/Dashboard) echo "Logged in to $app" ;;
        *) echo "FAIL: login to $app ($location)"; exit 1 ;;
    esac
done

# SQLite: the data is in the volume
curl -s -b "$jar" "http://app-sqlite:8080/EditEmpresa?code=1" | grep -q 'SQLite Company' \
    || { echo "FAIL: the company is not in the SQLite site"; exit 1; }
test -s /sqlite/db/facturascripts.sqlite
# The password that FacturaScripts takes as a secret is of this site, and nobody else can read it
[ "$(wc -c < /sqlite/db/.db_password)" -eq 64 ] && [ "$(stat -c %a /sqlite/db/.db_password)" = 600 ] \
    || { echo "FAIL: the SQLite site has no secret of its own"; exit 1; }

# Files of MyFiles need the token of FacturaScripts, and the volume is not served
for path in app:8080/MyFiles/routes.json app:8080/volume/MyFiles/routes.json app-sqlite:8080/volume/db/facturascripts.sqlite app-sqlite:8080/volume/db/.db_password; do
    code=$(curl --silent --output /dev/null --write-out '%{http_code}' "http://$path")
    case "$code" in
        403|404) echo "$path answers $code" ;;
        *) echo "FAIL: $path answers $code"; exit 1 ;;
    esac
done
echo "All tests passed"
