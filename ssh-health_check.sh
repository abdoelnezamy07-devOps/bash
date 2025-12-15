#!/usr/bin/env bash
#Server_health_check.sh
# A DevOps capstone project script to check the health of multiple remote servervia ssh
#
# Usage: ./Server_health_check.sh -f <server_list_file> -u <remote_user>
#


# Part1--- Strict Mode ----
# set -e: exit immediatly if any commands fails
# set -u: exit if an undefined variables is used
# set -o pipefail: if any command in a pipeline fails, treat the whole pipeline as failed

set -euo pipefail

# Part2--- Clean Up ----
# We create a temporary log file to record everything
# mktemp creates a secure temporary file that won't clash with existing files
LOG_FILE=$(mktemp /tmp/server_health.XXXXXX)
readonly LOG_FILE
# 'readonly' means this value cannot be changed along script

# --- Function Definitions ---
#
#1- Log an informational message to both screen and log file
log_info() {
	echo "[INFO] $1 " | tee -a "$LOG_FILE"
}
#2- Log an error message to stderr and to the log file
log_error() {
	echo "[Error] $1 " | tee -a "$LOG_FILE" >&2
}	
#3- Print script usage
print_usage() {
	echo "Usage: $0 -f <server_list_file> -u <remote_user>"
	echo "-f: path to a file containing a list of servers (one per line)."
	echo "-u: The remote SSH user to connect as."
	echo "-h: Display this help message."
}

#4- This fuction will clean up after the script
cleanup() {
	echo "Cleaning up temporary log file: $LOG_FILE"
	rm -f "$LOG_FILE"
}

# trap is the "hook". We tell it:
# "Whenever this script exits for any reason (EXIT),
# or receives INT/TERM signals, call the cleanup function."
trap cleanup EXIT INT TERM

echo "Script started.Log file created at: $LOG_FILE"


# This function performs the actual health check on a remote server
check_server() {
local server="$1"
local user="$2"
log_info "--- Checking Server: $server ---"
# Use an SSH here-document to send a batch of commands in one connection
# ssh -n to use it inside script and dont use in background
# ssh -o to use one choose like ConnectTimeout=5 and so on ....
ssh -n -o ConnectTimeout=5 "${user}@${server}" << 'EOF'
# 1. Uptime Check
echo "--- System Uptime ---"
uptime
# 2. Disk Check (Root partition)
echo "--- Disk Usage (Root /) ---"
# NR==2 means print only the second line of df output
df -h / | awk 'NR==2 {print "Used: " $5 " (" $3 "/" $2 ")"}'
# 3. Memory Check
echo "--- Memory Usage ---"
free -m | awk 'NR==2 {
printf "Used: %sMB / Total: %sMB (%.2f%%)\n", $3, $2, ($3/$2)*100
}'
# 4. Security Check (SSH brute-force failures)
echo "--- Security (SSH) ---"
AUTH_LOG="/var/log/auth.log"
if [[ -f "$AUTH_LOG" ]]; then
count=$(grep -c "Failed password" "$AUTH_LOG")
echo "Failed SSH Attempts: $count"
else
echo "Failed SSH Attempts: auth log not found."
fi
EOF
log_info "--- Finished Check: $server ---"
}

# Main function: core logic of the script
main() {
  local server_file=""
  local remote_user=""
  
  # --- Argument Parsing (using getopts) ---
   # getopts with while deals with option or flags and has special vaiable stores in is $OPTARG
   # Using (:)before every flag or option its meaning (after getopts) give me permission to create my own output
   #  but in this we have to define (\?) and (:)
  while getopts ":f:u:h" opt; do
	  case $opt in
		f)
			server_file="$OPTARG"
			;;
		u)
			remote_user="$OPTARG"
			;;
		h)
			print_usage
			exit 0
			;;
		\?) #Invalid option (flag)
		       log_error "Invalid Option: -$OPTARG"
		       print_usage
		       exit 1
		       ;;
	        :) #Missing value(argument) for an option (a flag) 
		       log_error "Option -$OPTARG requires an argument"
		       print_usage
		       exit 2
		       ;;
		esac
	done

		       
# --- Input Validation ---
if [[ -z "$server_file" || -z "$remote_user" ]];
then 
	log_error "Missing required arguments."
	print_usage
	exit 3
fi

if [[ ! -f "$server_file" ]];
then 
	log_error "Server file not found: $server_file"
	exit 4
fi
# Define an empty array to hold the servers
declare -a servers=()
# Read the server file line by line (safe method)
while IFS= read -r line;
do
	if [[ -z "$line" || "$line" == \#* ]]; ##if the $line is empty or commented
	  then
		  continue ##skip this loop (line)
	fi
	# Add the server to the array
	servers=+"$line"
done < "$server_file"

if [[ ${#servers[@]} -eq 0 ]];
then
	log_error "No servers found in $server_file. Exiting."
	exit 5
fi

## Every thing is okay 
log_info "Configuration valid. Starting health checks..."
# ----Script Entry point----
#--call main function with all script arguments...
  # After reading Array
log_info "Found ${#servers[@]} servers to check. Starting..."

  # Lopping on Array
for server_host in "${servers[@]}"; do
check_server "$server_host" "$remote_user"
done
log_info "All checks completed."

}

# Execution 
main "$@"



