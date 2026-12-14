#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm   \
	cmake                 \
	desktop-file-utils    \
	gcc                   \
	gettext               \
	git                   \
	git-lfs               \
	gtk4                  \
	hicolor-icon-theme    \
	libadwaita            \
	meson                 \
	ninja                 \
	openssh               \
	pkgconf               \
	rust                  \
	zlib

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano

echo "Building Gitte from source..."
echo "---------------------------------------------------------------"
git clone https://codeberg.org/ckruse/Gitte ./Gitte && (
	cd ./Gitte

	git fetch --tags origin
	TAG=$(git tag --sort=-v:refname | grep -vi 'rc\|alpha\|beta' | head -1)
	git checkout "$TAG"
	echo "${TAG#v}" > ~/version

	# Use the sharun-wrapped askpass helper from the AppImage
	git apply ../patches/*.patch

	meson setup build --prefix=/usr --buildtype=release
	meson compile -C build
	meson install -C build
)
