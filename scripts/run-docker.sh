#!/bin/bash

docker build -t vuln-demo ..
docker run -it --hostname EHD vuln-demo
