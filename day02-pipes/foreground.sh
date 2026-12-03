#!/bin/bash
# Preparing your StartupX server... this takes a few seconds.
while [ ! -f /tmp/.b2b-ready ]; do sleep 1; done
clear
# Mission: find the IP with the most FAILED logins in /var/log/startupx/access.log
# 1. Set your Instagram handle:  echo "your_instagram_handle" > ~/handle.txt
# 2. Save the attacker's IP to ~/answer.txt, then click Check.
# 3. Get your flag:  getflag   (then DM it to @devops_with_prasanna)
