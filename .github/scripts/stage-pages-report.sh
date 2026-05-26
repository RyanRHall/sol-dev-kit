#!/usr/bin/env bash
set -euo pipefail

tool=$1
report_path=$2
pr_number=${3:-${PR_NUMBER:?PR_NUMBER is required}}

dest="fuzz-reports/${tool}/pr-${pr_number}"
publish_dir="${RUNNER_TEMP}/pages-publish-${tool}"
mkdir -p "${publish_dir}"
cp "${report_path}" "${publish_dir}/index.html"

owner="${GITHUB_REPOSITORY_OWNER}"
repo="${GITHUB_REPOSITORY#*/}"
page_url="https://${owner}.github.io/${repo}/${dest}/"

{
  echo "publish_dir=${publish_dir}"
  echo "destination_dir=${dest}"
  echo "page_url=${page_url}"
} >> "${GITHUB_OUTPUT:?GITHUB_OUTPUT is required}"
