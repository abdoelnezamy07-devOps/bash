#!/bin/bash

FILE="employee.csv"

if [ $UID -ne 0 ]
	then
		echo "You need root previllage"
		exit 
fi

if [ ! -f $FILE ]
then 
	echo "File not exist $FILE "
fi

while IFS=, read -r full_name user_name
	do
		password=$(openssl rand -base64 12)
		useradd -m -c "$full_name" $user_name
		echo "$user_name:$password" | chpasswd
		chage -d 0 "$user_name"
		echo "user created $user_name"
		echo "Fullname: $full_name"
		echo "Random password: $password"
		echo "---------------------------"
		echo "$user_name,$password" >> out.txt
done < $FILE






