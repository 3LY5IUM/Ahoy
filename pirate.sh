#! /bin/bash

MAX_TRIES=6
DOWNLOAD_DIR="/Users/elysium/Downloads/"

set -euo pipefail
# this is the set command that will make sure the script exits on fail (-e) treats unset variables as error (-u) and exts a pipline if any command in the pipeline fails(-o pipfail).



function parse_arg(){
	# in the function all arg are those pssed to the function and not the main script.

	while [[ $# -gt 0 ]]; do
		case "$1" in
			"--help" | "-h" )
				get_help
				exit 0
				;;
			"-v"|"--version"|"--about")
				show_version
				exit 0
				;;
			"-D"|"--dry-run")
				DRY_RUN=1
				shift
				;;
			"-d"|"--download-dir")
				if [[ "$2" == "-*" ]]; then
					echo " --download-dir requirs an search query"
					exit 8
				fi

				DOWNLOAD_DIR="$2"
				shift 2
				;;
			"-t" | "--max-tries")
				MAX_TRIES="$2"
				shift 2
				;;
			"--search-type" | "-s")
				sel_type="$2"
				shift 2
				;;
			"--category" | "-c")
				if [[ -z "${code:-}" ]] && [[ "$2" != "-*" ]] && [[ "$2" =~ [0-9]+ ]] ; then
					code="$2"
					shift 2
				else
					echo "option --category requirs a code number, if you don't know the codes please use the interactive fzf menu by skipping this option"
					exit 9
				fi
				;;
			-*)
				echo "Unknown option"
				exit 7
				;;
			*)
				if [[ -z "${query:-}" ]]; then
					query="$1"
					echo "searching for $query"
				fi
				shift
				;;
		esac
	done


}


# function to check if the site is reachable.
function reachable(){
	if ping -q -o thepiratebaye.org > /dev/null 2>&1; then
		echo 0
	else 
		echo 1
	fi
}

# function to make the Epoch time in human readable format and then change the json values..
function htime(){
	declare -a new_dates

	while read -r obj; do
		new_dates+=( "$(gdate --date="@$obj" +"%G %b %a %T")" )
	done < <(jq -r '.[] | .added' "$temp_file")

	tmpfile=$(mktemp)

	i=0 
	jq -c '.[]' "$temp_file" | while read -r obj; do
	new_date="${new_dates[$i]}"
	echo "$obj" | jq --arg date "$new_date" '.added = $date'
	((i++))
done | jq -s '.' > "$tmpfile" && mv "$tmpfile" "$temp_file"

}

function contains_element(){

	local needle=$1
	shift
	local element
	for element in "$@"; do
		if [[ "$element" == "$needle" ]]; then
			return 0  # found
		fi
	done
	return 1
}


# function that displays the different searchtype
function menu(){
	declare -a searchtype=("search" "top100" "recent")

	if [[ -n "${sel_type:-}" ]]; then
		if contains_element "$sel_type" "${searchtype[@]}"; then
			echo "$sel_type"
			return 0
		else
			echo "chose from the following options for search type: ${searchtype[@]}"
		fi
	fi
	echo "${searchtype[@]}" | tr ' ' '\n' |  fzf
}

# fzf function to select the category and return the category code.
function cat_menu(){
	if [[ -z "${code:-}" ]]; then
		declare -A cats=(
			["All"]="0"
			["Audio"]="100"
			["Audio_Music"]="101"
			["Audio_Audio_books"]="102"
			["Audio_Sound_clips"]="103"
			["Audio_FLAC"]="104"
			["Audio_Other"]="199"
			["Video"]="200"
			["Video_Movies"]="201"
			["Video_Movies_DVDR"]="202"
			["Video_Music_videos"]="203"
			["Video_Movie_clips"]="204"
			["Video_TV_shows"]="205"
			["Video_Hadheld"]="206"
			["Video_HD_Movies"]="207"
			["Video_HD_TV_shows"]="208"
			["Video_3D"]="209"
			["Video_CAM_TS"]="210"
			["Video_UHD_4k_Movies"]="211"
			["Video_UHD_4k_TV_shows"]="212"
			["Video_Other"]="299"
			["Application"]="300"
			["Application_Windows"]="301"
			["Application_Mac"]="302"
			["Application_UNIX"]="303"
			["Application_Handheld"]="304"
			["Application_IOS"]="305"
			["Application_Android"]="306"
			["Application_Other_OS"]="399"
			["Games"]="400"
			["Games_PC"]="401"
			["Games_Mac"]="402"
			["Games_PSx"]="403"
			["Games_XBOX360"]="404"
			["Games_Wii"]="405"
			["Games_Handheld"]="406"
			["Games_IOS"]="407"
			["Games_Android"]="408"
			["Games_Other"]="499"
			["Porn"]="500"
			["Porn_Movies"]="501"
			["Porn_DVDR"]="502"
			["Porn_Pictures"]="503"
			["Porn_Games"]="504"
			["Porn_HD_Movies"]="505"
			["Porn_Movie_clips"]="506"
			["Porn_UHD_4k_Movies"]="507"
			["Porn_Other"]="599"
			["Other"]="600"
			["Other_E-books"]="601"
			["Other_Comics"]="602"
			["Other_Pictures"]="603"
			["Other_Covers"]="604"
			["Other_Physibles"]="605"
			["Other_Other"]="699"
		)
		selected_option=$(echo "${!cats[@]}" | tr ' ' '\n'| sort  | fzf)
		selected_option=${selected_option:-"All"}


		code=${cats["$selected_option"]}
		echo "$code"
	else


		echo "using the provided category \"$code\" " >&2
		echo "$code"
	fi


}

# making the url based on the searchtype and category code.
function geturl(){
	if [[ "$sel_type" == "search" ]]; then
		Base_URL="https://thepiratebaye.org/api.php?url=/q.php?q=$query&cat=$cat_code"
	elif [[ "$sel_type" == "recent" ]]; then
		Base_URL="https://thepiratebaye.org/api.php?url=/precompiled/data_top100_recent"
	elif [[ "$sel_type" == "top100" ]]; then
		if [[ "$cat_code" == "0" ]]; then
			Base_URL="https://thepiratebaye.org/api.php?url=/precompiled/data_top100_all"
		else
			Base_URL="https://thepiratebaye.org/api.php?url=/precompiled/data_top100_$cat_code"
		fi
	else
		echo "invalid selection type"
		exit 5
	fi

}


function fetch_results() {
	attempt=0
	while [[ "$attempt" -lt "$MAX_TRIES" ]]; do
		if curl -s "${Base_URL}.json" > "$temp_file" ; then
			break;
		fi

		echo "connection reset.. Attempt: $attempt"
		attempt=$((attempt + 1))
		sleep 0.5

	done

	if [[ "$attempt" -eq "$MAX_TRIES" ]]; then
		exit 6
	fi

	no_results_returned=$(jq '.[] | select(.id == "0")' "$temp_file" )

	if [[ -n "${no_results_returned:-}" ]]; then
		echo "no results retured for the query \"$query\" " >&2
		exit 9
	fi


}


# functino to change the categroy codes in json to category names.
function json_pre(){
	garbage=$(mktemp)
	jq '
	def catmap: {
		"0": "All", "101": "Audio_Music", "102": "Audio_Audio_books", "103": "Audio_Sound_clips", "104": "Audio_FLAC", "199": "Audio_Other", "201": "Video_Movies", "202": "Video_Movies_DVDR", "203": "Video_Music_videos", "204": "Video_Movie_clips", "205": "Video_TV_shows", "206": "Video_Hadheld", "207": "Video_HD_Movies", "208": "Video_HD_TV_shows", "209": "Video_3D", "210": "Video_CAM_TS", "211": "Video_UHD_4k_ Movies", "212": "Video_UHD_4k_TV_shows", "299": "Video_Other", "301": "Application_Windows", "302": "Application_Mac", "303": "Application_UNIX", "304": "Application_Handheld", "305": "Application_IOS", "306": "Application_Android", "399": "Application_Other_OS", "401": "Games_PC", "402": "Games_Mac", "403": "Games_PSx", "404": "Games_XBOX360", "405": "Games_Wii", "406": "Games_Handheld", "407": "Games_IOS", "408": "Games_Androi", "499": "Games_Othe", "500": "Porn_Movies", "501": "Porn_Movies", "502": "Porn_DVDR", "503": "Porn_Pictures", "504": "Porn_Games", "505": "Porn_HD_Movies", "506": "Porn_Movie_clips", "507": "Porn_UHD_4k_Movies", "599": "Porn_Other", "601": "Other_E-books", "602": "Other_Comics", "603": "Other_Pictures", "604": "Other_Covers", "605": "Other_Physibles", "699": "Other_Other"
	};

if type == "array" then
	map(.category = (catmap[.category | tostring] // .category)) | map(.size = (( (.size | tonumber)/1024/1024/1024) | tostring + " GB" // .size))
else
	.
end ' "$temp_file" > "$garbage"
mv "$garbage" "$temp_file"
}

function checks(){
	# checks and exits with exit code 2 if no reult is returned.
	if [[ "$?" == "35" ]]; then
		echo "connection reset [curl error]"
		exit 35
	fi
	if [[ "$sel_type" != "recent" ]]; then
		if [[ $(jq -r '.[] | .id' "$temp_file") == "0" ]]; then
			echo "No results found for your query."
			exit 2
		fi
	elif [[ -s "$temp_file" ]]; then
		echo "No response from the server."
		exit 3
	fi
}

# function to sort stuff.. call it before converting date and size to human readable formats.
function sorting(){
	garbage=$(mktemp)
	declare -a sort_opt=("relevance|default" "seeders" "date_newest" "date_oldest" "size_highest" "size_smallest")
	opt=$(echo "${sort_opt[@]}" | tr ' ' '\n'| fzf)
	if [[ "$opt" == "date_newest" ]]; then
		jq 'sort_by(.added) | reverse' "$temp_file" > "$garbage"
		mv "$garbage" "$temp_file"
	elif [[ "$opt" == "date_oldest" ]]; then
		jq 'sort_by(.added)' "$temp_file" > "$garbage"
		mv "$garbage" "$temp_file"
	elif [[ "$opt" == "seeders" ]]; then
		jq 'sort_by(.seeders| tonumber) | reverse' "$temp_file" > "$garbage"
		mv "$garbage" "$temp_file"
	elif [[ "$opt" == "size_highest" ]]; then
		jq 'sort_by(.size | tonumber) | reverse' "$temp_file" > "$garbage"
		mv "$garbage" "$temp_file"
	elif [[ "$opt" == "size_smallest" ]]; then
		jq 'sort_by(.size | tonumber)' "$temp_file" > "$garbage"
		mv "$garbage" "$temp_file"
	fi

}


function load_more(){

	((page++))
	new_json=$(mktemp)
	curl -s "${Base_URL}_${page}.json" > "$new_json"

	merged=$(jq -s '.[0] + .[1]' "$temp_file" "$new_json")
	echo "$merged" > "$temp_file"


}

function get_help(){
	echo """ 
	USAGE: $0 [OPTIONS]

	OPTIONS:
	-h, --help          Show this sassy help message (you found it!)
	-v, --version       Print version and swagger level
	-d, --download-dir  Change download directory (default: ~/Downloads/)
	-t, --tries         Max connection attempts (default: 6)
	-c, --category      Skip category selection menu
	-s, --search-type   Direct search mode (skip the fancy menus)
	-D, --dry-run	    Doesn't actually downloads the torrents.

	SEARCH MODES:
	search              Hunt for specific torrents (interactive)
	top100              Today's most popular digital contraband
	recent              Fresh off the digital printing press

	CATEGORIES:
	Use category codes or let the fancy fzf menu handle it:
	0=All, 100=Audio, 200=Video, 300=Applications, 400=Games
	500=Adult, 600=Other (because life is complicated) 

	"""
}

function show_version(){

	echo """
	┌─────────────────────────────────────────────────────────────────┐
	│             		Pirate-Search				  │
	│                                                                 │
	│    Because finding torrents shouldn't be harder than sailing    │
	│    the seven seas... unless the wind's against you.             │
	│     ~3LY5IUM							  │      								  
	└─────────────────────────────────────────────────────────────────┘

	LEGAL DISCLAIMER:
	This script is for educational purposes only. The developers are not
	responsible for your questionable life choices, angry letters from
	copyright holders, or explaining to your ISP why your bandwidth
	usage looks like a small country's internet consumption.

	Remember: With great power comes great responsibility... and
	occasionally, strongly worded emails from legal departments.

	BUGS:
	Probably. Report them if you dare: https://github.com/yourrepo/issues
	Or don't. We'll probably ignore them anyway. ¯\_(ツ)_/¯

	EXIT CODES:
	0    Success (you should have started downloading ur stuff..)
	1    General failure (script had trust issues)
	2    No results found (the void stared back)
	3    Network unreachable (check your internet, genius)
	5    Invalid selection (read the manual next time)
	6    Connection timeout (patience is a virtue)
	35   Curl error (blame the network gods)
	"""


}

function exiting(){
	echo "Interrupted—exiting."
	exit 1
}


trap ' exiting' INT


if [[ $(reachable) -eq 1 ]]; then
	echo "Site not reachable"
	exit 3
fi

parse_arg "$@"

sel_type=$(menu)

# calling the function to select the category.
if [[ "$sel_type" != "recent" ]]; then
	cat_code=$(cat_menu)
fi

# aksing the user for the search query.
if [[ "$sel_type" == "search" ]]; then
	if [[ -z "${query:-}" ]]; then
		read -rp "search on piratebay: "  query
	fi
	query=$(jq -rn --arg x "$query" '$x|@uri')
fi

# calling the function to set Base_URL.
geturl

# storing the result in a temp result file.
temp_file=$(mktemp)
# curl -s "${Base_URL}.json" > "$temp_file"
fetch_results 

# performs checks like if the site if there is no response or if returned around output.
# checks


# call the sorting function before modifing time or other stuff
# sorting
htime
json_pre 


page=0


if [[ "$sel_type" == "recent" ]]; then
	while :;do
		result=$(jq -r --color-output '.[] | "\(.id)\t\(.name)"' "$temp_file")
		result="Load more"$'\n'"Sort"$'\n'"$result"

		IdnName=$( echo "$result" | fzf --header "Options: [Load More] or [Sort]" --preview "id=\$(echo {} | cut -f 1); jq --color-output '.[] | select((.id|tostring) == \"'\$id'\")' '$temp_file'")
		if [[ "$IdnName" == "Load more" ]]; then
			load_more 
			continue
		elif [[ "$IdnName" == "Sort" ]]; then
			sorting
			continue
		else
			break
		fi
	done

else

	while :; do
		result=$(jq -r --color-output '.[] | "\(.id)\t\(.name)"' "$temp_file")
		IdnName=$( echo "$result"$'\n'"Sort" | fzf --preview "id=\$(echo {} | cut -f 1); jq --color-output '.[] | select((.id|tostring) == \"'\$id'\")' '$temp_file'")
		if [[ "$IdnName" == "Sort" ]]; then
			sorting
		else
			break
		fi

	done

fi




#extracts id from IdnName variable.
id=$(echo "$IdnName" | cut -d $'\t' -f 1)
name=$(echo "$IdnName" |cut -d $'\t' -f 2- | awk '{$1=$1; print}')
# gets the json object that has the matching selected id.
selected_json_object=$(jq ".[] | select(.id ==  \"$id\")"  "$temp_file")
# anything can be now extracted from the selected_json_object variable.. like info_hash.
# NOTE: that this is a object and not an array.
info_hash=$(echo "$selected_json_object"| jq -r ".info_hash")
# echo "$name"
# echo "$info_hash"

# starts transmission and checks 
# line 2 adds the torrent
if [[ "${DRY_RUN:-0}" -ne 1 ]]; then
	pgrep -f transmission-daemon > /dev/null || (transmission-daemon && osascript -e 'display notification "starting to daemon" with title "transmission"')
	transmission-remote -w "$DOWNLOAD_DIR" -ep -a "magnet:?xt=urn:btih:$info_hash" && osascript -e "display notification \"$name\" with title \"Downloading\" subtitle \"Added to Transmission\""
fi 
