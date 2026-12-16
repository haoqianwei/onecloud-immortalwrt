#!/usr/bin/env bash
set -euo pipefail
(cd out && sha256sum -c sha256sums.txt)
info=out/build-info.json
ref=$(jq -er .immortalwrt "$info")
[[ $ref =~ ^v25\.12\.[0-9]+$ ]]
[[ $(jq -r .builder_commit "$info") == "$GITHUB_SHA" ]]
[[ $(jq -r .profile "$info") == "$PROFILE" ]]
case "$PROFILE" in
  full) alias=latest; suffix=; latest=true ;;
  lite|no-core) alias=$PROFILE; suffix="-$PROFILE"; latest=false ;;
  *) exit 1 ;;
esac
image="ghcr.io/$(echo "$GITHUB_REPOSITORY" | tr '[:upper:]' '[:lower:]')"
version=${ref#v}
tag="$version-r$GITHUB_RUN_NUMBER.$GITHUB_RUN_ATTEMPT$suffix"
docker buildx build --load --platform linux/arm/v7 -f Dockerfile \
  --label "org.opencontainers.image.source=$GITHUB_SERVER_URL/$GITHUB_REPOSITORY" \
  --label "org.opencontainers.image.revision=$GITHUB_SHA" \
  --label "org.opencontainers.image.version=$tag" -t "$image:$tag" out/
docker image inspect "$image:$tag" | jq -e '.[0] | .Os=="linux" and .Architecture=="arm" and .Variant=="v7"'
{
  echo "OneCloud WS1608 · linux/arm/v7 · $PROFILE"
  echo
  jq -r '"- ImmortalWrt \(.immortalwrt) (\(.immortalwrt_commit))",
    "- OpenClash \(if .openclash=="" then "none" else .openclash end)",
    "- mihomo \(.mihomo.version // "none")"' "$info"
  echo "- Docker macvlan 自动识别 IP 和网关，关闭 LAN DHCP。root 默认空密码，请在可信局域网首次登录后设置。"
  echo "- docker pull $image:$tag"
  echo "- [部署说明]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/blob/$GITHUB_SHA/README.md)"
} > release-notes.md
gh release create "$tag" out/* --draft --target "$GITHUB_SHA" \
  --title "OneCloud ImmortalWrt $tag" --notes-file release-notes.md
echo "$GH_TOKEN" | docker login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
docker push "$image:$tag"
for name in "sha-${GITHUB_SHA:0:12}$suffix" "$version$suffix" "25.12$suffix" "$alias"; do
  docker tag "$image:$tag" "$image:$name"
  docker push "$image:$name"
done
gh release edit "$tag" --draft=false --latest="$latest"
