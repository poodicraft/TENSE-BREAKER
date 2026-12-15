# Vercel build step for tense-breaker.vercel.app.
# Deployed with this file as build.sh plus website/vercel.json, using
# buildCommand "sh build.sh" and outputDirectory "public".
# It pulls the site and installer from GitHub at a fixed commit, so the
# 27 MB setup file is served from the site itself. Update SHA to redeploy.
set -e
SHA=76009b7940a9e596e01639ddf61f8ad011a8696e
rm -rf public src
mkdir -p public src
curl -fsSL "https://codeload.github.com/poodicraft/tense-breaker/tar.gz/$SHA" -o src.tgz
tar -xzf src.tgz -C src --strip-components=1
cp -r src/website/. public/
rm -f public/vercel.json
cp src/release/TenseBreaker-Setup.exe public/TenseBreaker-Setup.exe
ls -la public public/img
