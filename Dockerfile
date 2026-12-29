FROM debian:trixie-slim

ARG NB_USER=jovyan
ARG NB_UID=1000
ENV USER=${NB_USER}
ENV HOME=/home/${NB_USER}
ENV DEBIAN_FRONTEND=noninteractive
ENV MAMBA_ROOT_PREFIX=/home/${NB_USER}/mamba

RUN useradd --create-home --shell /bin/bash --uid ${NB_UID} ${NB_USER}

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg xz-utils bzip2 dbus-x11 htop nano \
    python3 python3-pip python3-venv && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN apt-get update && apt-get install -y --no-install-recommends \
    tigervnc-standalone-server xfce4 xfce4-terminal && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --from=mambaorg/micromamba:latest /bin/micromamba /usr/local/bin/micromamba
COPY --from=node:22-bookworm-slim /usr/local/bin/ /usr/local/bin/
COPY --from=node:22-bookworm-slim /usr/local/lib/node_modules/ /usr/local/lib/node_modules/

RUN TS_URL="https://tailscale.com" && curl -fsSL "${TS_URL}/install.sh" | sh && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir \
    jupyterhub jupyterlab jupyter-remote-desktop-proxy jupyter-server-proxy
ENV PATH="/opt/venv/bin:${PATH}"

RUN echo 'alias tailscale="tailscale --socket=\$HOME/.tailscale/tailscaled.sock"' >> ${HOME}/.bashrc

WORKDIR ${HOME}
COPY --chown=${NB_UID}:${NB_UID} . ${HOME}/
RUN npm install && chmod +x ${HOME}/start

USER ${NB_USER}
ENTRYPOINT ["/home/jovyan/start"]
CMD ["jupyter", "lab", "--ip=0.0.0.0"]
