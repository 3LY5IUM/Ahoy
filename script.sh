#! /bin/bash

# fzf menu to select the catogary and return the catogary code.
function cat_menu(){
	declare -A cats=(
    ["All"]="0"
    ["Audio_Music"]="101"
    ["Audio_Audio_books"]="102"
    ["Audio_Sound_clips"]="103"
    ["Audio_FLAC"]="104"
    ["Audio_Other"]="199"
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
    ["Application_Windows"]="301"
    ["Application_Mac"]="302"
    ["Application_UNIX"]="303"
    ["Application_Handheld"]="304"
    ["Application_IOS"]="305"
    ["Application_Android"]="306"
    ["Application_Other_OS"]="399"
    ["Games_PC"]="401"
    ["Games_Mac"]="402"
    ["Games_PSx"]="403"
    ["Games_XBOX360"]="404"
    ["Games_Wii"]="405"
    ["Games_Handheld"]="406"
    ["Games_IOS"]="407"
    ["Games_Androi"]="408"
    ["Games_Othe"]="499"
    ["Porn_Movies"]="500"
    ["Porn_Movies"]="501"
    ["Porn_DVDR"]="502"
    ["Porn_Pictures"]="503"
    ["Porn_Games"]="504"
    ["Porn_HD_Movies"]="505"
    ["Porn_Movie_clips"]="506"
    ["Porn_UHD_4k_Movies"]="507"
    ["Porn_Other"]="599"
    ["Other_E-books"]="601"
    ["Other_Comics"]="602"
    ["Other_Pictures"]="603"
    ["Other_Covers"]="604"
    ["Other_Physibles"]="605"
    ["Other_Other"]="699"
)
selected_option=$(echo ${!cats[@]} | tr ' ' '\n' | fzf)

if [ -z "$selected_option" ]; then
	echo "select a valid cat";
	exit 1;
fi

code=${cats["$selected_option"]}
echo $code

}


cat_code=$(cat_menu)

declare -A cats=(
["0"]="All" ["101"]="Audio_Music" ["102"]="Audio_Audio_books" ["103"]="Audio_Sound_clips" ["104"]="Audio_FLAC" ["199"]="Audio_Other" ["201"]="Video_Movies" ["202"]="Video_Movies_DVDR" ["203"]="Video_Music_videos" ["204"]="Video_Movie_clips" ["205"]="Video_TV_shows" ["206"]="Video_Hadheld" ["207"]="Video_HD_Movies" ["208"]="Video_HD_TV_shows" ["209"]="Video_3D" ["210"]="Video_CAM_TS" ["211"]="Video_UHD_4k_ Movies" ["212"]="Video_UHD_4k_TV_shows" ["299"]="Video_Other" ["301"]="Application_Windows" ["302"]="Application_Mac" ["303"]="Application_UNIX" ["304"]="Application_Handheld" ["305"]="Application_IOS" ["306"]="Application_Android" ["399"]="Application_Other_OS" ["401"]="Games_PC" ["402"]="Games_Mac" ["403"]="Games_PSx" ["404"]="Games_XBOX360" ["405"]="Games_Wii" ["406"]="Games_Handheld" ["407"]="Games_IOS" ["408"]="Games_Androi" ["499"]="Games_Othe" ["500"]="Porn_Movies" ["501"]="Porn_Movies" ["502"]="Porn_DVDR" ["503"]="Porn_Pictures" ["504"]="Porn_Games" ["505"]="Porn_HD_Movies" ["506"]="Porn_Movie_clips" ["507"]="Porn_UHD_4k_Movies" ["599"]="Porn_Other" ["601"]="Other_E-books" ["602"]="Other_Comics" ["603"]="Other_Pictures" ["604"]="Other_Covers" ["605"]="Other_Physibles" ["699"]="Other_Other"
)




read -p "search on piratebay: "  query
site=https://thepiratebaye.org/api.php\?url\=/q.php\?q\=$query\&cat\=$cat_code 
result_file= $(curl -s $site -o ~/Desktop/code/piratebay/tem.json)

#id=$(cat ~/Desktop/piratebay/tem.json | jq '.[]|select(.name == \"$new_name\")')

#getting details
# -m is for multi select
# TODO: fix the multiple matching in this...
name=$(cat ~/Desktop/code/piratebay/tem.json | jq -r --color-output '.[].name' | fzf --preview 'cat tem.json | jq --color-output  | grep --color -A 10 -B 1 -E {}')
info_hash=$(cat ~/Desktop/code/piratebay/tem.json | jq -r --arg new_name "$name" '.[] | select(.name == $new_name)| .info_hash' )
#id=$(cat ~/Desktop/piratebay/tem.json | jq '.[]|select(.name == \"$new_name\")')

echo $name
echo $info_hash

#starts transmission and checks 
# pgrep -f transmission-daemon > /dev/null || (transmission-daemon && osascript -e 'display notification "starting to daemon" with title "transmission"')
# adds torrent
#transmission-remote -w ~/Desktop/piratebay/ -ep -a "magnet:?xt=urn:btih:$info_hash" && osascript -e 'display notification "Added to Transmission" with title "Downloading" subtitle "$name"'


