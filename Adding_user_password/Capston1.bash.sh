#!/bin/bash

read -p "Enter your fullname " name
read -p "Enter your username " user

INFO="$name,$user"

read -p "Your data are okay $INFO [y/n] " input

case $input in  
	N | n)
		echo "Try again"
		exit
		;;
	Y | y)
		echo "$INFO"  >> employee.csv
		;;
	*)
		exit
		;;
esac

echo "Your data has been saved successfully $INFO "
		
