#!/bin/sh

prepare_php_source() (
    cd "$sourcePath/php" || exit 1
    archive="php-$version.tar.xz"
    target="php$PHP_VER"
    if [ "$action" != upgrade ] && grep -Fqx "#define PHP_VERSION \"$version\"" "$target/main/php_version.h" 2>/dev/null; then
        exit 0
    fi

    stage=$(mktemp -d "./.php$PHP_VER.XXXXXX") || exit 1
    trap 'rm -rf "$stage"' EXIT
    verify_archive() {
        if command -v sha256sum >/dev/null 2>&1; then
            printf '%s  %s\n' "$source_sha256" "$1" | sha256sum -c -
        else
            printf '%s  %s\n' "$source_sha256" "$1" | shasum -a 256 -c -
        fi
    }
    if [ ! -s "$archive" ] || ! verify_archive "$archive"; then
        for base in https://www.php.net/distributions https://mirrors.nju.edu.cn/php; do
            if curl -fsSL --retry 2 --connect-timeout 15 -o "$stage/download" "$base/$archive" &&
                verify_archive "$stage/download"; then
                mv "$stage/download" "$archive" || exit 1
                break
            fi
        done
        verify_archive "$archive" || exit 1
    fi
    tar -Jxf "$archive" -C "$stage" || exit 1
    test -x "$stage/php-$version/configure" || exit 1
    if [ -d "$target" ]; then
        mv "$target" "$stage/previous" || exit 1
    fi
    mv "$stage/php-$version" "$target" || exit 1
)
