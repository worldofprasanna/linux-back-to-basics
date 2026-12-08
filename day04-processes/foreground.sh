#!/bin/bash
# Preparing your StartupX server... this takes a few seconds.
while [ ! -f /tmp/.b2b-ready ]; do sleep 1; done
clear
# Mission: something is eating the CPU. Find it, stop it, and make sure it STAYS stopped.
# 1. Set your Instagram handle:  echo "your_instagram_handle" > ~/handle.txt
# 2. Stop the CPU hog for good, then click Check.
# 3. Get your flag:  getflag   (then DM it to @devops_with_prasanna)
