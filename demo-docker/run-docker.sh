#!/bin/bash

cd "$(dirname "$0")/.."        # go to project root
docker build -t vuln-demo -f demo-docker/Dockerfile .
docker run -it --hostname EHD --name demo vuln-demo
