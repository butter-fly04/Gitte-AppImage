#!/bin/sh

set -eu

ARCH=$(uname -m)
VERSION=$(cat ~/version)
export ARCH VERSION
export OUTPATH=./dist
export ADD_HOOKS="self-updater.hook"
export UPINFO="gh-releases-zsync|${GITHUB_REPOSITORY%/*}|${GITHUB_REPOSITORY#*/}|latest|*$ARCH.AppImage.zsync"
export ICON=/usr/share/icons/hicolor/scalable/apps/de.wwwtech.gitte.svg
export DESKTOP=/usr/share/applications/de.wwwtech.gitte.desktop
export DEPLOY_GTK=1
export GTK_DIR=gtk-4.0
export DEPLOY_LOCALE=1
export STARTUPWMCLASS=de.wwwtech.gitte # Default to Wayland's wmclass. For X11, GTK_CLASS_FIX will force the wmclass to be the Wayland one.
export GTK_CLASS_FIX=1

# Gitte drives the git CLI for cloning, fetching, pushing, staging, stashing
# and submodules, and git-lfs for LFS repositories, so bundle all of them.
# Arch installs most dashed git builtins as symlinks to the main git binary;
# only the real helper binaries and shell scripts are added here.
set -- /usr/bin/gitte                      \
       /usr/libexec/gitte/gitte-askpass    \
       /usr/bin/git                        \
       /usr/bin/git-lfs                    \
       /usr/bin/ssh                        \
       /usr/bin/ssh-keygen                 \
       /usr/lib/git-core/git-remote-https  \
       /usr/share/gitte                    \
       /usr/share/git-core

for helper in /usr/lib/git-core/*; do
	[ -f "$helper" ] || continue
	[ -L "$helper" ] && continue
	set -- "$@" "$helper"
done

# Deploy dependencies
quick-sharun "$@"

# quick-sharun only picks up ELF files and files with a shebang, so the
# shebang-less git shell libraries and the mergetools data are copied by hand
cp -v /usr/lib/git-core/git-sh-setup        \
      /usr/lib/git-core/git-sh-i18n         \
      /usr/lib/git-core/git-mergetool--lib  \
      ./AppDir/bin/
cp -rv /usr/lib/git-core/mergetools ./AppDir/bin/mergetools

# Point the bundled git at the deployed helper binaries and templates
{
	echo 'GIT_EXEC_PATH=${SHARUN_DIR}/bin'
	echo 'GIT_TEMPLATE_DIR=${SHARUN_DIR}/share/git-core/templates'
} >> ./AppDir/.env

# Sanity checks for the bundled git
./AppDir/bin/git --version
./AppDir/bin/git --exec-path
./AppDir/bin/git lfs version
./AppDir/bin/ssh -V

# Turn AppDir into AppImage
quick-sharun --make-appimage

# Test the final app
quick-sharun --test ./dist/*.AppImage
