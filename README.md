# docker-o3de-sdk

Image Docker de build pour les projets **O3DE (Open 3D Engine)** sur Linux. Elle embarque le SDK O3DE préinstallé + la toolchain de compilation, prête pour la CI (Forgejo Actions / GitHub Actions) ou un build local.

## Contenu de l'image

- Base: `ubuntu:24.04` (libstdc++ compatible avec les binaires O3DE précompilés) + `node:20` (requis par `actions/checkout` dans un job conteneur).
- O3DE SDK `26.10.0` installé dans `/opt/O3DE/<version>` (téléchargé depuis `o3debinaries.org`, checksum SHA256 vérifié).
- Python runtime O3DE provisionné (`get_python.sh`) + paquet Python `o3de`.
- Toolchain: `clang-18` / `clang++-18` / `lld-18`, `cmake`/`ctest`/`cpack` (SDK) sur le `PATH`, `ninja-build`, `ccache`, `g++`.
- Dépendances runtime/build O3DE: X11/xcb, Wayland, Vulkan/Mesa, Xvfb, etc.
- `WORKDIR /workspace`.

Variables d'environnement définies dans l'image:

| Variable | Valeur |
|---|---|
| `O3DE_SDK_PATH` | `/opt/O3DE/26.10.0` |
| `O3DE_VERSION` | (ARG de build, défaut `26.10.0`) |
| `CC` | `clang-18` |
| `CXX` | `clang++-18` |

## Tags publiés

Le workflow CI pousse l'image sur Docker Hub **uniquement lors d'un push de tag git**:

- `<DOCKERHUB_USERNAME>/o3de-sdk:<tag-git>`
- `<DOCKERHUB_USERNAME>/o3de-sdk:latest`

> Le nom exact du dépôt Docker Hub dépend du secret `DOCKERHUB_USERNAME` configuré dans ce repo (ex. `pich02/o3de-sdk:26.10.0`).

## Utilisation

### Pull

```sh
docker pull <dockerhub-user>/o3de-sdk:26.10.0
```

### Build local d'un projet O3DE

Depuis la racine de votre projet O3DE (celui qui contient `project.json` / `CMakeLists.txt`):

```sh
docker run --rm -it \
  -v "$PWD":/workspace \
  -w /workspace \
  <dockerhub-user>/o3de-sdk:26.10.0 bash
```

Dans le conteneur:

```sh
# 1) Enregistrer le moteur et le projet
"$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine
"$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"

# 2) Configurer
cmake -B build/linux -S . -G "Ninja Multi-Config" \
  -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" \
  -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"

# 3) Compiler (profile)
cmake --build build/linux --target <MonProjet>.GameLauncher Editor --config profile -j 6
```

### Utilisation avec GPU NVIDIA (rendu Vulkan / headless)

Prérequis hôte: pilote NVIDIA installé + [nvidia-container-toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html) configuré pour Docker, puis vérification:

```sh
docker run --rm --gpus all --env NVIDIA_DRIVER_CAPABILITIES=graphics,utility ubuntu:24.04 nvidia-smi
```

Lancer le conteneur avec accès GPU:

```sh
docker run --rm -it \
  --gpus all \
  --device=/dev/dri \
  -e NVIDIA_VISIBLE_DEVICES=all \
  -e NVIDIA_DRIVER_CAPABILITIES=graphics,compute,utility \
  -v "$PWD":/workspace \
  -w /workspace \
  <dockerhub-user>/o3de-sdk:26.10.0 bash
```

Vérifier le GPU dans le conteneur:

```sh
nvidia-smi
vulkaninfo --summary | grep -i nvidia
ls -l /dev/dri
```

Exemple de smoke test headless (Xvfb + GameLauncher), comme en CI:

```sh
"$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine
"$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"
cmake -B build/linux -S . -G "Ninja Multi-Config" \
  -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"
cmake --build build/linux --target <MonProjet>.GameLauncher --config profile -j 6

Xvfb :99 -screen 0 1920x1080x24 &
export DISPLAY=:99
./build/linux/bin/profile/<MonProjet>.GameLauncher --rhi=vulkan --NullRenderer=0
```

> `NVIDIA_DRIVER_CAPABILITIES` doit inclure `graphics` pour l'ICD Vulkan NVIDIA. Sans `nvidia-container-toolkit` / `--gpus all`, le conteneur ne verra pas le GPU (rendu logiciel/llvmpipe ou échec Vulkan).

### Exemple CI (Forgejo Actions)

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    container:
      image: <dockerhub-user>/o3de-sdk:26.10.0
    steps:
      - uses: actions/checkout@v4
      - name: Register engine and project
        run: |
          "$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine
          "$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"
      - name: Configure
        run: |
          cmake -B build/linux -S . -G "Ninja Multi-Config" \
            -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" \
            -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"
      - name: Build
        run: cmake --build build/linux --target <MonProjet>.GameLauncher --config profile -j 6
```

> Pour le traitement d'assets headless, utiliser `AssetProcessorBatch` fourni par le SDK:  
> `"$O3DE_SDK_PATH/bin/Linux/profile/Default/AssetProcessorBatch" --project-path "$PWD" --platform linux`

## Build / publication de l'image

Le workflow `.forgejo/workflows/build-image.yml`:

- build sur `workflow_dispatch` (validation, **pas de push**) et sur push de **tag git** ;
- push Docker Hub uniquement sur tag git (nécessite les secrets `DOCKERHUB_USERNAME` et `DOCKERHUB_TOKEN`).

Publier une nouvelle version:

```sh
git tag 26.10.0
git push origin 26.10.0
```

## Fichiers

- `Dockerfile` — définition de l'image.
- `.forgejo/workflows/build-image.yml` — build CI + push sur tag.
