#!/bin/bash

docker build -t kernel-ascent-demo ..
docker run -it --hostname EHD kernel-ascent-demo
