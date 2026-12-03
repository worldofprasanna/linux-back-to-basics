#!/bin/bash
# Preparing your StartupX server... this takes a few seconds.
while [ ! -f /tmp/.b2b-ready ]; do sleep 1; done
clear
# Mission: the website is down. Point /opt/startupx/current back at the last GOOD release.
# 1. Set your Instagram handle:  echo "your_instagram_handle" > ~/handle.txt
# 2. Fix the symlink, then click Check.
# 3. Get your flag:  getflag   (then DM it to @devops_with_prasanna)
