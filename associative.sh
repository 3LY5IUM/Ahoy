#!/bin/bash

declare -A categaries=( ["key"]="hello" ["key2"]="hi")


echo ${!categaries[@]}
