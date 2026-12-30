# AGENTS.md — docker-o3de-sdk

## But du repo
Repo dédié à la construction/publication de l'image Docker **O3DE SDK** utilisée par les projets O3DE (ex. `spacegame-o3de`) pour compiler en CI.

## Fichiers clés
- `Dockerfile` — image SDK O3DE (Ubuntu 24.04, SDK `/opt/O3DE/<version>`, clang-18, cmake/ninja, deps Vulkan/X11/Wayland/Xvfb). Ne copie rien du contexte: le SDK est téléchargé depuis `o3debinaries.org` (SHA256 vérifié).
- `.forgejo/workflows/build-image.yml` — build de l'image; **push Docker Hub uniquement sur tag git**. `workflow_dispatch` = build de validation sans push.

## Utilisation de l'image (référence)
- Image: `<DOCKERHUB_USERNAME>/o3de-sdk:<tag>` (ex. `pich02/o3de-sdk:26.10.0`), `WORKDIR /workspace`.
- Env: `O3DE_SDK_PATH=/opt/O3DE/26.10.0`, `CC=clang-18`, `CXX=clang++-18`.
- Séquence type dans un job/projet O3DE:
  1. `"$O3DE_SDK_PATH/scripts/o3de.sh" register --this-engine`
  2. `"$O3DE_SDK_PATH/scripts/o3de.sh" register -pp "$PWD"`
  3. `cmake -B build/linux -S . -G "Ninja Multi-Config" -DO3DE_ENGINE_PATH="$O3DE_SDK_PATH" -DCMAKE_MODULE_PATH="$O3DE_SDK_PATH/cmake"`
  4. `cmake --build build/linux --target <Target> --config profile -j 6`

## Règles / gotchas
- **Push = tag git uniquement.** Ne pas réintroduire de push sur branche. Pour publier: `git tag <version> && git push origin <version>`.
- Le push requiert les secrets Actions du repo: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`. Sans eux, le build manuel passe (nom d'image fallback `local/o3de-sdk`) mais le push sur tag échouera au login.
- Le runner Forgejo monte déjà `/var/run/docker.sock` dans le conteneur de job: **ne pas** ajouter `volumes: - /var/run/docker.sock:/var/run/docker.sock` (erreur `Duplicate mount point`).
- Le job tourne dans `node:20-bookworm` et installe un **Docker CLI statique 27.5.1** (le `docker.io` de bookworm, API 1.41, est trop vieux face au daemon runner API >= 1.44).
- Ne pas modifier la version/URL/SHA256 du SDK sans mise à jour cohérente du tag d'image publié.
- Le Dockerfile ne `COPY` aucun fichier du contexte: le contexte de build (`.`) n'a pas d'impact sur le contenu de l'image.
