FROM python:3.12-slim

RUN apt-get update && apt-get install -y \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

RUN apt-get update && apt-get install -y git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /backend

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY dependencies.txt .
RUN pip install --upgrade pip \
    && pip install -r dependencies.txt

CMD ["tail", "-f", "/dev/null"]