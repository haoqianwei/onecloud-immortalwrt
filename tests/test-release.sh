#!/usr/bin/env bash
set -euo pipefail
root=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir out
export PATH="$tmp:$PATH" GITHUB_REPOSITORY=Owner/onecloud GITHUB_SHA=abcdef123456789
export GITHUB_RUN_NUMBER=12 GITHUB_RUN_ATTEMPT=1 GITHUB_ACTOR=test GH_TOKEN=fake GITHUB_SERVER_URL=https://github.com
cat > docker <<'MOCK'
#!/bin/sh
echo "$*" >> calls
case "$*" in
  'image inspect'*) echo '[{"Os":"linux","Architecture":"arm","Variant":"v7"}]' ;;
  'login'*) cat >/dev/null ;;
  'push'*) [ -z "${FAIL_PUSH:-}" ] || exit 1 ;;
esac
MOCK
printf '#!/bin/sh\necho "$*" >> calls\n' > gh
chmod +x docker gh
for profile in full lite no-core; do
    : > calls
    echo "{\"builder_commit\":\"$GITHUB_SHA\",\"immortalwrt\":\"v25.12.2\",\"profile\":\"$profile\",\"openclash\":\"\"}" > out/build-info.json
    (cd out && sha256sum build-info.json > sha256sums.txt)
    PROFILE=$profile "$root/scripts/release.sh"
    if [[ $profile == full ]]; then
        grep -Fx 'push ghcr.io/owner/onecloud:latest' calls
    else
        grep -Fx "push ghcr.io/owner/onecloud:$profile" calls
        if grep -q ':latest' calls; then exit 1; fi
    fi
    grep '^release edit ' calls
done
: > calls
if FAIL_PUSH=1 PROFILE=no-core "$root/scripts/release.sh"; then exit 1; fi
if grep -q '^release edit ' calls; then exit 1; fi
