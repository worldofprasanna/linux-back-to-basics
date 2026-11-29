#!/bin/bash
echo "Preparing your StartupX server..."
while [ ! -f /tmp/.b2b-ready ]; do sleep 1; done
clear
echo "Mission: find the ONE live API key (sk-live-...) leaked in /opt/startupx/conf.d/"
echo "Save it to ~/answer.txt, then click Check."
