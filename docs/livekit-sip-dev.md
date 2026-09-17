# livekit-sip (local build)

`compose.yml` runs `image: livekit-sip:local`, built by `make sip-build` from `$LIVEKIT_SIP_SRC` on top of `$LIVEKIT_SIP_BASE`.

## Build prerequisites

- A published `lasuite/livekit-sip` image of the `-gst` variant (default `lasuite/livekit-sip:1.0.1-sip-video-gst`). It ships GStreamer **1.28** under `/opt/gst-1.28`, headers and pkg-config files included, so GStreamer is never rebuilt.
- Everything else (Go **1.25**, `pkg-config`, `libopus-dev`, `libopusfile-dev`, `libsoxr-dev`, `zlib1g-dev`, `libunwind-dev`) is installed inside the build stage.

## Source layout

```
parent/
├── roomkit-visio/    # this repo
└── livekit-sip/      # https://github.com/suitenumerique/livekit-sip @ branch sip-video-v2
```

Clone:

```sh
git clone -b sip-video-v2 https://github.com/suitenumerique/livekit-sip.git ../livekit-sip
```

Override the path with `LIVEKIT_SIP_SRC` and the base image with `LIVEKIT_SIP_BASE`:

```sh
LIVEKIT_SIP_SRC=path/to/livekit-sip make sip-build
LIVEKIT_SIP_BASE=lasuite/livekit-sip:sip-video-v2-gst make sip-build
```

## Workflow

```sh
make sip-build       # docker build livekit-sip:local from $LIVEKIT_SIP_SRC
make sip-rebuild     # build + force-recreate the running container
make logs SVC=livekit-sip
```

`make bootstrap` calls `sip-build`.

## Targets

| Target | Action |
| --- | --- |
| `make sip-build` | `docker build -f docker/livekit-sip/Dockerfile --build-arg BASE=$LIVEKIT_SIP_BASE -t livekit-sip:local $LIVEKIT_SIP_SRC` |
| `make sip-rebuild` | `make sip-build` + `docker compose up -d --force-recreate livekit-sip` |

## Build internals

```
docker build \
  -f docker/livekit-sip/Dockerfile \
  --build-arg BASE=$LIVEKIT_SIP_BASE \
  -t livekit-sip:local \
  $LIVEKIT_SIP_SRC
```

`docker/livekit-sip/Dockerfile` mirrors the `builder` stage of livekit-sip's `build/sip/Dockerfile`: it compiles `cmd/livekit-sip` against `/opt/gst-1.28` of the base image (`PKG_CONFIG_PATH=/opt/gst-1.28/lib/pkgconfig`, RPATH `/opt/gst-1.28/lib`), checks the RPATH with `readelf`, then copies the binary over the one of the base image. Go module and build caches are BuildKit cache mounts, so rebuilds only recompile what changed. livekit-sip's own `build/sip/Dockerfile` needs a `gst` build context holding the GStreamer deb and is not used here.

## GStreamer pipeline dumps

Set `gst.dump_dot: true` in `docker/livekit-sip/config/livekit-sip.yaml` to make livekit-sip write a Graphviz `.dot` file for each pipeline state change. Container path `/tmp/gst-dots` is bind-mounted to `./gst-dots/` on the host.

Each `.dot` file is one pipeline at a given state transition: elements, pads, negotiated caps, queues, buffer occupancy. Filenames look like `0.00.00.123456789-pipeline-name-READY_PAUSED.dot` (wall-clock offset + state change). Render with `dot -Tpng <file>.dot -o <file>.png` if Graphviz is installed.

```sh
# After flipping gst.dump_dot to true:
docker compose up -d --force-recreate livekit-sip
# Reproduce the issue
ls gst-dots/
# Wipe dumps
make gst-clear
```

`gst-dots/` is gitignored (only `.gitkeep` tracked). `gst.gst_debug` in the same YAML sets GStreamer log verbosity; output goes to `make logs SVC=livekit-sip`.

## Troubleshooting

- **`docker build` fails on Go modules** — `go mod download` in `$LIVEKIT_SIP_SRC` first.
- **`unrecognized config field`** — sync `docker/livekit-sip/config/livekit-sip.yaml` with the branch's schema.
- **Container keeps the old binary after a build** — use `make sip-rebuild`. `make restart` does not pick up a new image.
