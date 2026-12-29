#!/usr/bin/env sh
apk --no-cache add curl

# Check that the database is available
echo "Waiting for FacturaScripts to be ready"
while ! nc -w 1 app 8080; do
    # Show some progress
    echo -n '.';
    sleep 1;
done
echo "FacturaScripts is ready"
# Give it another 3 seconds.
sleep 3;

curl --silent --fail http://app:8080/login | grep -i 'facturascripts'

# Files of MyFiles need the token of FacturaScripts, and the volume is not served
for path in MyFiles/routes.json volume/MyFiles/routes.json; do
    code=$(curl --silent --output /dev/null --write-out '%{http_code}' "http://app:8080/$path")
    case "$code" in
        403|404) echo "/$path answers $code" ;;
        *) echo "FAIL: /$path answers $code"; exit 1 ;;
    esac
done
