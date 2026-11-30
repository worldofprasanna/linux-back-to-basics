#!/bin/bash
# Preparing your StartupX server... this takes a few seconds.
while [ ! -f /tmp/.b2b-ready ]; do sleep 1; done
clear
# Mission: find the ONE live API key (sk-live-...) leaked in /opt/startupx/conf.d/
# 1. Set your Instagram handle:  echo "your_instagram_handle" > ~/handle.txt
# 2. Find the key, save it to ~/answer.txt, then click Check.
# 3. Get your flag:  getflag   (then DM it to @devops_with_prasanna)
