#!/usr/bin/env bash
# Regenerates clients/dart from contracts/openapi.yaml.
# Dev and CI run this same script, then `git diff --exit-code -- clients/dart`.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="7.28.0"
jar_name="openapi-generator-cli-${version}.jar"
url="https://repo1.maven.org/maven2/org/openapitools/openapi-generator-cli/${version}/${jar_name}"
# SHA-256 of the Maven Central jar org.openapitools:openapi-generator-cli:7.28.0.
# Maven Central publishes SHA-1 (openapi-generator-cli-7.28.0.jar.sha1)
# a10cb96f3df8ce586151cb1dc8d6b00d566a0a8a and does not publish SHA-256.
# This digest is of that same artifact.
sha256="5790e99b92fb0d3c423aebe524222fbb7b835e7088bafcc4f241f93f73845b00"

cache="${XDG_CACHE_HOME:-${HOME}/.cache}/gifto"
mkdir -p "${cache}"
jar="${cache}/${jar_name}"

if [[ ! -f "${jar}" ]] || ! echo "${sha256}  ${jar}" | sha256sum --status -c -; then
  tmp="$(mktemp)"
  curl -fsSL -o "${tmp}" "${url}"
  echo "${sha256}  ${tmp}" | sha256sum -c -
  mv "${tmp}" "${jar}"
fi

stage="$(mktemp -d)"
java -jar "${jar}" generate \
  -i "${root}/contracts/openapi.yaml" \
  -g dart \
  -o "${stage}" \
  --additional-properties=hideGenerationTimestamp=true,pubName=gifto_api,pubVersion=0.1.0 \
  --global-property=apiTests=false,modelTests=false,apiDocs=false,modelDocs=false

out="${root}/clients/dart"
mkdir -p "$(dirname "${out}")"
rm -rf "${out}"
mv "${stage}" "${out}"
