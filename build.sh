#!/bin/bash

export DOCKER_DEFAULT_PLATFORM="linux/amd64"

set -eu

docker() {
    if [[ "${PUSH:-0}" -eq 0 ]] && [[ "$1" == "push" ]]; then
        return
    fi

    if command -v docker &>/dev/null; then
        command docker "$@"
        return
    fi

    if command -v podman &>/dev/null; then
        command podman "$@"
        return
    fi
}

PUSH=0
if (( $# > 0 )) && [[ "$1" == "--push" ]]; then
    PUSH=1
    shift
fi

build_image() {
    APP_NAME="$1"
    echo "[+] Started building ${APP_NAME}"

    BASE_IMAGE="$(head -n1 ./Containerfile | cut -d' ' -f2)"
    APP_VERSION="$(docker run --rm "${BASE_IMAGE}" apk --no-cache --update search --exact "${APP_NAME}")"
    APP_VERSION="${APP_VERSION#"${APP_NAME}"-}"
    echo "    Found app version: ${APP_VERSION} with base image"

    IMAGE_ID="$(docker build -q -f Containerfile .)"

    echo "    Tagging as:"
    VERSION="${APP_VERSION}"
    while [[ "${VERSION}" = *.* ]]; do
        docker tag "${IMAGE_ID}" "docker.io/eyedevelop/${APP_NAME}:${VERSION}"
        docker push "docker.io/eyedevelop/${APP_NAME}:${VERSION}"
        echo "      - ${VERSION}"

        VERSION="${VERSION%.*}"
    done

    docker tag "${IMAGE_ID}" "docker.io/eyedevelop/${APP_NAME}:${VERSION}"
    docker push "docker.io/eyedevelop/${APP_NAME}:${VERSION}"
    echo "      - ${VERSION}"

    docker tag "${IMAGE_ID}" "docker.io/eyedevelop/${APP_NAME}:latest"
    docker push "docker.io/eyedevelop/${APP_NAME}:latest"
    echo "      - latest"
}

IMAGES=("$@")
if (( "${#IMAGES[@]}" == 0 )); then
    for image in */; do
        IMAGES+=("${image}")
    done
fi

for image in "${IMAGES[@]}"; do
    ( cd "${image}" && build_image "$(basename -- "${image}")" )
done

echo "Done!"
