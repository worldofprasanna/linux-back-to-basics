#!/bin/bash
# Preparing your StartupX server... this takes a few seconds.
while [ ! -f /tmp/.b2b-ready ]; do sleep 1; done
clear
# Mission: customers can't pay. This server can't reach PayKaro, our payment gateway.
# 1. Set your Instagram handle:  echo "your_instagram_handle" > ~/handle.txt
# 2. See it fail:  curl http://api.paykaro.in/health   Fix it, then click Check.
# 3. Then fix this server's DNS so dig works too (step 2).
# 4. Get your flag:  getflag   (then DM it to @devops_with_prasanna)
