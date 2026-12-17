# Vercel build step for tense-breaker.vercel.app.
# Deployed with this file as build.sh plus website/vercel.json, using
# buildCommand "sh build.sh" and outputDirectory "public".
# It pulls the site and installer from GitHub at a fixed commit, so the
# 28 MB setup file and the browser build are served from the site itself. Update SHA to redeploy.
set -e
SHA=b686c7bba6b3ffb883c83a45e2386b028a1f87ae
rm -rf public src
mkdir -p public src
curl -fsSL "https://codeload.github.com/poodicraft/tense-breaker/tar.gz/$SHA" -o src.tgz
tar -xzf src.tgz -C src --strip-components=1
cp -r src/website/. public/
rm -f public/vercel.json public/.gdignore
cp src/release/TenseBreaker-Setup.exe public/TenseBreaker-Setup.exe
ls -la public public/img public/play
