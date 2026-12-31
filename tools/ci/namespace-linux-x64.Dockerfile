# Custom Namespace GitHub Actions base image for kevmok/myaku linux-x64 runners.
# Applied via:
#   nsc github profile update --profile_id ghpf_3p2ui513008ti --dockerfile tools/ci/namespace-linux-x64.Dockerfile
ARG NAMESPACE_BASE_IMAGE_REF=""
FROM ${NAMESPACE_BASE_IMAGE_REF} AS base

USER root
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
    clang lld llvm cmake ninja-build pkg-config patchelf \
    glslang-tools spirv-tools spirv-cross \
    xvfb xauth mesa-vulkan-drivers \
    libasound2-dev libdbus-1-dev libudev-dev \
    libx11-dev libxext-dev libxrandr-dev libxi-dev libxfixes-dev libxcursor-dev libxss-dev libxtst-dev \
    libwayland-dev libxkbcommon-dev libvulkan-dev \
    && rm -rf /var/lib/apt/lists/*
USER runner
