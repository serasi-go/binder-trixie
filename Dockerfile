FROM debian:trixie-slim

ARG NB_USER=jovyan
ARG NB_UID=1000
ENV USER=${NB_USER}
ENV HOME=/home/${NB_USER}
ENV DEBIAN_FRONTEND=noninteractive

# 1. User wajib MyBinder
RUN useradd --create-home --shell /bin/bash --uid ${NB_UID} ${NB_USER}

# 2A. Install alat dasar & Python dulu (ringan)
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg xz-utils dbus-x11 htop nano \
    python3 python3-pip python3-venv && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 2B. Install Desktop Xfce & VNC secara terpisah
RUN apt-get update && apt-get install -y --no-install-recommends \
    tigervnc-standalone-server xfce4 xfce4-terminal && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 2C. Install Browser Midori (super ringan ~15 MB, tanpa sandbox error)
RUN apt-get update && apt-get install -y --no-install-recommends \
    midori && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 3. Salin Node.js v22 & npm langsung
COPY --from=node:22-bookworm-slim /usr/local/bin/ /usr/local/bin/
COPY --from=node:22-bookworm-slim /usr/local/lib/node_modules/ /usr/local/lib/node_modules/

# 4. Install Tailscale resmi
RUN TS_URL="https://tailscale.com" && curl -fsSL "${TS_URL}/install.sh" | sh && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 5. Install JupyterLab & Remote Desktop
RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir \
    jupyterhub jupyterlab jupyter-remote-desktop-proxy jupyter-server-proxy
ENV PATH="/opt/venv/bin:${PATH}"

# 6. Pasang alias Tailscale & ikon Midori di layar Desktop
RUN echo 'alias tailscale="tailscale --socket=\$HOME/.tailscale/tailscaled.sock"' >> ${HOME}/.bashrc && \
    mkdir -p ${HOME}/Desktop && \
    cp /usr/share/applications/*midori*.desktop ${HOME}/Desktop/midori.desktop 2>/dev/null || true && \
    chown -R ${NB_UID}:${NB_UID} ${HOME}/Desktop

# 7. Salin proyek & install Express
WORKDIR ${HOME}
COPY --chown=${NB_UID}:${NB_UID} . ${HOME}/
RUN npm install && chmod +x ${HOME}/start

USER ${NB_USER}
ENTRYPOINT ["/home/jovyan/start"]
CMD ["jupyter", "lab", "--ip=0.0.0.0"]
