#!/bin/bash

# ==============================================================================
# PirateFZF
# ==============================================================================
# Description: Interactive terminal-based search tool for The Pirate Bay
# Author: elysium
# Version: 2.0
# Requirements: jq, fzf, curl, gdate (GNU date)
# ==============================================================================

# Set strict error handling
set -euo pipefail
# this is the set command that will make sure the script exits on fail (-e) treats unset variables as error (-u) and exts a pipline if any command in the pipeline fails(-o pipfail).

# Global variables
readonly SCRIPT_NAME="$(basename "$0")"
readonly SCRIPT_VERSION="2.0"
readonly SITE_URL="thepiratebaye.org"
readonly API_BASE="https://${SITE_URL}/api.php"

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m' # No Color

# ==============================================================================
# HELP AND USAGE FUNCTIONS
# ==============================================================================

# Display help message
function show_help() {
    cat << EOF
${BLUE}${SCRIPT_NAME} v${SCRIPT_VERSION}${NC}
${BLUE}===================================================${NC}

${YELLOW}DESCRIPTION:${NC}
    Interactive terminal-based search tool for The Pirate Bay.
    Allows searching, browsing, and selecting torrents through a 
    user-friendly interface.

${YELLOW}USAGE:${NC}
    ${SCRIPT_NAME} [OPTIONS]

${YELLOW}OPTIONS:${NC}
    -h, --help          Show this help message and exit
    -v, --version       Show version information
    -c, --check-deps    Check if all required dependencies are installed
    --no-color          Disable colored output

${YELLOW}DEPENDENCIES:${NC}
    The following tools must be installed:
    • jq      - JSON processor (install: brew install jq)
    • fzf     - Fuzzy finder (install: brew install fzf)
    • curl    - HTTP client (usually pre-installed)
    • gdate   - GNU date (install: brew install coreutils)

${YELLOW}USAGE FLOW:${NC}
    1. Script checks if The Pirate Bay is reachable
    2. Choose search type: search, top100, or recent
    3. Select category (if applicable)
    4. Enter search query (if searching)
    5. Browse results with sorting and pagination options
    6. Select a torrent to get its magnet link info

${YELLOW}SEARCH TYPES:${NC}
    • search  - Search for specific content
    • top100  - Browse top 100 torrents by category
    • recent  - View recently uploaded torrents

${YELLOW}FEATURES:${NC}
    • Interactive category selection
    • Multiple sorting options (date, seeders, size)
    • Pagination for large result sets
    • Real-time preview of torrent details
    • Human-readable file sizes and dates

${YELLOW}LEGAL WARNING:${NC}
    ${RED}This script is for educational purposes only.${NC}
    ${RED}Downloading copyrighted content may be illegal in your jurisdiction.${NC}
    ${RED}Use responsibly and respect copyright laws.${NC}

${YELLOW}EXAMPLES:${NC}
    ${SCRIPT_NAME}              # Start interactive mode
    ${SCRIPT_NAME} --help       # Show this help
    ${SCRIPT_NAME} --check-deps # Check dependencies

${YELLOW}TROUBLESHOOTING:${NC}
    • If "Site not reachable" appears, check your internet connection
    • If dependencies are missing, install them using package manager
    • For macOS users: install GNU coreutils for gdate command
    • Press Ctrl+C to exit at any time

EOF
}

# Display version information
function show_version() {
    echo "${SCRIPT_NAME} version ${SCRIPT_VERSION}"
}

# ==============================================================================
# DEPENDENCY AND SYSTEM CHECKS
# ==============================================================================

# Check if required dependencies are installed
function check_dependencies() {
    local missing_deps=()
    local deps=("jq" "fzf" "curl" "gdate")
    
    echo -e "${BLUE}Checking dependencies...${NC}"
    
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing_deps+=("$dep")
            echo -e "${RED}✗ $dep is not installed${NC}"
        else
            echo -e "${GREEN}✓ $dep is installed${NC}"
        fi
    done
    
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        echo -e "\n${RED}Missing dependencies detected!${NC}"
        echo -e "${YELLOW}Please install the following:${NC}"
        for dep in "${missing_deps[@]}"; do
            case "$dep" in
                "jq")
                    echo "  • jq: brew install jq  (or apt-get install jq)"
                    ;;
                "fzf")
                    echo "  • fzf: brew install fzf  (or apt-get install fzf)"
                    ;;
                "curl")
                    echo "  • curl: Usually pre-installed, try: brew install curl"
                    ;;
                "gdate")
                    echo "  • gdate: brew install coreutils  (provides GNU date as gdate)"
                    ;;
            esac
        done
        exit 1
    fi
    
    echo -e "\n${GREEN}All dependencies are installed!${NC}"
}

# Check if the site is reachable
function check_site_reachability() {
    echo -e "${BLUE}Checking site reachability...${NC}"
    
    if ping -q -c 1 -W 5 "$SITE_URL" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Site is reachable${NC}"
        return 0
    else
        echo -e "${RED}✗ Site is not reachable${NC}"
        echo -e "${YELLOW}This could be due to:${NC}"
        echo "  • Internet connectivity issues"
        echo "  • Site is down or blocked"
        echo "  • DNS resolution problems"
        echo ""
        echo "Please check your connection and try again."
        return 1
    fi
}

# ==============================================================================
# UTILITY FUNCTIONS
# ==============================================================================

# Print colored status messages
function print_status() {
    local color="$1"
    local message="$2"
    echo -e "${color}${message}${NC}"
}

# Print error and exit
function die() {
    print_status "$RED" "ERROR: $1"
    exit 1
}

# Create temporary file safely
function create_temp_file() {
    local temp_file
    # in bash || operator works is if else statement
    temp_file=$(mktemp) || die "Failed to create temporary file"
    echo "$temp_file"
}

# ==============================================================================
# CORE SCRIPT FUNCTIONS
# ==============================================================================

# Enhanced time conversion function
function convert_epoch_to_human() {
    local temp_file="$1"
    local tmpfile new_date
    
    if [[ ! -f "$temp_file" ]] || [[ ! -s "$temp_file" ]]; then
        print_status "$YELLOW" "Warning: No data to process for time conversion"
        return 0
    fi
    
    print_status "$BLUE" "Converting timestamps to human-readable format..."
    
    # Create array of human-readable dates
    declare -a new_dates
    while read -r obj; do
        if [[ -n "$obj" && "$obj" != "null" ]]; then
            new_dates+=("$(gdate --date="@$obj" +"%Y %b %a %H:%M" 2>/dev/null || echo "Invalid Date")")
        else
            new_dates+=("Unknown Date")
        fi
    done < <(jq -r '.[] | .added // empty' "$temp_file" 2>/dev/null)
    
    # Update JSON with human-readable dates
    tmpfile=$(create_temp_file)
    local i=0
    
    jq -c '.[]' "$temp_file" 2>/dev/null | while read -r obj; do
        if [[ $i -lt ${#new_dates[@]} ]]; then
            new_date="${new_dates[$i]}"
            echo "$obj" | jq --arg date "$new_date" '.added = $date' 2>/dev/null
        else
            echo "$obj" | jq '.added = "Unknown Date"' 2>/dev/null
        fi
        ((i++))
    done | jq -s '.' > "$tmpfile" 2>/dev/null && mv "$tmpfile" "$temp_file"
}

# Enhanced menu function with better user guidance
function show_search_menu() {
    local searchtype=("search" "top100" "recent")
    
    echo -e "\n${BLUE}Select search type:${NC}"
    echo "• search  - Search for specific content"
    echo "• top100  - Browse top 100 torrents by category"
    echo "• recent  - View recently uploaded torrents"
    echo ""
    
    printf '%s\n' "${searchtype[@]}" | fzf \
        --prompt="Search type: " \
        --height=40% \
        --layout=reverse \
        --border \
        --header="Use ↑↓ to navigate, Enter to select, Esc to exit"
}

# Enhanced category menu with better organization
function show_category_menu() {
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
        ["Video_Handheld"]="206"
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
    
    echo -e "\n${BLUE}Select category:${NC}"
    
    local selected_option
    selected_option=$(printf '%s\n' "${!cats[@]}" | sort | fzf \
        --prompt="Category: " \
        --height=60% \
        --layout=reverse \
        --border \
        --header="Use ↑↓ to navigate, Enter to select, Esc to exit")
    
    selected_option=${selected_option:-"All"}
    echo "${cats[$selected_option]}"
}

# Enhanced URL builder with validation
function build_search_url() {
    local sel_type="$1"
    local query="${2:-}"
    local cat_code="${3:-0}"
    
    case "$sel_type" in
        "search")
            if [[ -z "$query" ]]; then
                die "Search query cannot be empty"
            fi
            # URL encode the query
            query=$(printf '%s' "$query" | jq -rn --arg x "$(cat)" '$x|@uri')
            echo "${API_BASE}?url=/q.php?q=$query&cat=$cat_code"
            ;;
        "recent")
            echo "${API_BASE}?url=/precompiled/data_top100_recent"
            ;;
        "top100")
            if [[ "$cat_code" == "0" ]]; then
                echo "${API_BASE}?url=/precompiled/data_top100_all"
            else
                echo "${API_BASE}?url=/precompiled/data_top100_$cat_code"
            fi
            ;;
        *)
            die "Invalid search type: $sel_type"
            ;;
    esac
}

# Enhanced JSON preprocessing with better error handling
function preprocess_json_data() {
    local temp_file="$1"
    local tmpfile
    
    if [[ ! -f "$temp_file" ]] || [[ ! -s "$temp_file" ]]; then
        print_status "$YELLOW" "Warning: No data to preprocess"
        return 0
    fi
    
    print_status "$BLUE" "Processing torrent data..."
    
    tmpfile=$(create_temp_file)
    
    jq '
    def catmap: {
        "0": "All", "101": "Audio_Music", "102": "Audio_Audio_books", 
        "103": "Audio_Sound_clips", "104": "Audio_FLAC", "199": "Audio_Other",
        "201": "Video_Movies", "202": "Video_Movies_DVDR", "203": "Video_Music_videos",
        "204": "Video_Movie_clips", "205": "Video_TV_shows", "206": "Video_Handheld",
        "207": "Video_HD_Movies", "208": "Video_HD_TV_shows", "209": "Video_3D",
        "210": "Video_CAM_TS", "211": "Video_UHD_4k_Movies", "212": "Video_UHD_4k_TV_shows",
        "299": "Video_Other", "301": "Application_Windows", "302": "Application_Mac",
        "303": "Application_UNIX", "304": "Application_Handheld", "305": "Application_IOS",
        "306": "Application_Android", "399": "Application_Other_OS", "401": "Games_PC",
        "402": "Games_Mac", "403": "Games_PSx", "404": "Games_XBOX360",
        "405": "Games_Wii", "406": "Games_Handheld", "407": "Games_IOS",
        "408": "Games_Android", "499": "Games_Other", "501": "Porn_Movies",
        "502": "Porn_DVDR", "503": "Porn_Pictures", "504": "Porn_Games",
        "505": "Porn_HD_Movies", "506": "Porn_Movie_clips", "507": "Porn_UHD_4k_Movies",
        "599": "Porn_Other", "601": "Other_E-books", "602": "Other_Comics",
        "603": "Other_Pictures", "604": "Other_Covers", "605": "Other_Physibles",
        "699": "Other_Other"
    };
    
    if type == "array" then
        map(
            .category = (catmap[.category | tostring] // .category) |
            .size = (
                if (.size | type) == "string" then
                    if (.size | tonumber) > 0 then
                        ((.size | tonumber) / 1024 / 1024 / 1024 | tostring) + " GB"
                    else
                        .size
                    end
                else
                    (.size / 1024 / 1024 / 1024 | tostring) + " GB"
                end
            )
        )
    else
        .
    end
    ' "$temp_file" > "$tmpfile" 2>/dev/null && mv "$tmpfile" "$temp_file"
}

# Enhanced result validation
function validate_results() {
    local temp_file="$1"
    local sel_type="$2"
    
    if [[ ! -f "$temp_file" ]]; then
        die "Result file not found"
    fi
    
    if [[ ! -s "$temp_file" ]]; then
        print_status "$YELLOW" "No response from server or empty results"
        return 1
    fi
    
    # Check if results contain actual data
    if [[ "$sel_type" != "recent" ]]; then
        local first_id
        first_id=$(jq -r '.[0].id // empty' "$temp_file" 2>/dev/null)
        if [[ -z "$first_id" || "$first_id" == "0" ]]; then
            print_status "$YELLOW" "No results found for your query"
            return 1
        fi
    fi
    
    print_status "$GREEN" "Results validated successfully"
    return 0
}

# Enhanced sorting function
function sort_results() {
    local temp_file="$1"
    local tmpfile
    
    local sort_options=(
        "relevance|default"
        "seeders"
        "date_newest"
        "date_oldest"
        "size_highest"
        "size_smallest"
    )
    
    echo -e "\n${BLUE}Choose sorting option:${NC}"
    
    local selected_sort
    selected_sort=$(printf '%s\n' "${sort_options[@]}" | fzf \
        --prompt="Sort by: " \
        --height=40% \
        --layout=reverse \
        --border \
        --header="Select how to sort the results")
    
    if [[ -z "$selected_sort" || "$selected_sort" == "relevance|default" ]]; then
        print_status "$BLUE" "Using default sorting"
        return 0
    fi
    
    tmpfile=$(create_temp_file)
    
    case "$selected_sort" in
        "date_newest")
            jq 'sort_by(.added) | reverse' "$temp_file" > "$tmpfile"
            ;;
        "date_oldest")
            jq 'sort_by(.added)' "$temp_file" > "$tmpfile"
            ;;
        "seeders")
            jq 'sort_by(.seeders | tonumber) | reverse' "$temp_file" > "$tmpfile"
            ;;
        "size_highest")
            jq 'sort_by(.size | tonumber) | reverse' "$temp_file" > "$tmpfile"
            ;;
        "size_smallest")
            jq 'sort_by(.size | tonumber)' "$temp_file" > "$tmpfile"
            ;;
    esac
    
    mv "$tmpfile" "$temp_file"
    print_status "$GREEN" "Results sorted by $selected_sort"
}

# Enhanced load more function
function load_more_results() {
    local temp_file="$1"
    local base_url="$2"
    local page="$3"
    
    print_status "$BLUE" "Loading more results (page $((page + 1)))..."
    
    local new_json
    new_json=$(create_temp_file)
    
    if ! curl -s --max-time 10 "${base_url}_${page}.json" > "$new_json"; then
        print_status "$RED" "Failed to load more results"
        return 1
    fi
    
    if [[ ! -s "$new_json" ]]; then
        print_status "$YELLOW" "No more results available"
        return 1
    fi
    
    local merged
    merged=$(jq -s '.[0] + .[1]' "$temp_file" "$new_json" 2>/dev/null)
    
    if [[ -n "$merged" ]]; then
        echo "$merged" > "$temp_file"
        print_status "$GREEN" "Loaded additional results"
        return 0
    else
        print_status "$RED" "Failed to merge results"
        return 1
    fi
}

# ==============================================================================
# MAIN SCRIPT LOGIC
# ==============================================================================

# Parse command line arguments
function parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--version)
                show_version
                exit 0
                ;;
            -c|--check-deps)
                check_dependencies
                exit 0
                ;;
            --no-color)
                readonly RED=''
                readonly GREEN=''
                readonly YELLOW=''
                readonly BLUE=''
                readonly NC=''
                shift
                ;;
            *)
                die "Unknown option: $1. Use --help for usage information."
                ;;
        esac
    done
}

# Main function
function main() {
    # Show banner
    echo -e "${BLUE}"
    echo "========================================"
    echo "  PirateBay Search Script v${SCRIPT_VERSION}"
    echo "========================================"
    echo -e "${NC}"
    
    # Legal warning
    echo -e "${RED}LEGAL WARNING: This script is for educational purposes only."
    echo -e "Downloading copyrighted content may be illegal in your jurisdiction.${NC}"
    echo ""
    
    # Check dependencies
    check_dependencies
    
    # Check site reachability
    if ! check_site_reachability; then
        exit 3
    fi
    
    # Get search type
    local sel_type
    sel_type=$(show_search_menu)
    
    if [[ -z "$sel_type" ]]; then
        print_status "$YELLOW" "No search type selected. Exiting."
        exit 0
    fi
    
    # Get category (except for recent)
    local cat_code="0"
    if [[ "$sel_type" != "recent" ]]; then
        cat_code=$(show_category_menu)
    fi
    
    # Get search query (if needed)
    local query=""
    if [[ "$sel_type" == "search" ]]; then
        echo -e "\n${BLUE}Enter your search query:${NC}"
        read -r -p "Search: " query
        
        if [[ -z "$query" ]]; then
            die "Search query cannot be empty"
        fi
    fi
    
    # Build URL
    local search_url
    search_url=$(build_search_url "$sel_type" "$query" "$cat_code")
    
    # Fetch results
    print_status "$BLUE" "Fetching results..."
    local temp_file
    temp_file=$(create_temp_file)
    
    if ! curl -s --max-time 15 "${search_url}.json" > "$temp_file"; then
        die "Failed to fetch results from server"
    fi
    
    # Validate results
    if ! validate_results "$temp_file" "$sel_type"; then
        exit 2
    fi
    
    # Process results
    convert_epoch_to_human "$temp_file"
    preprocess_json_data "$temp_file"
    
    # Main result browsing loop
    local page=0
    
    while true; do
        local result options
        result=$(jq -r --color-output '.[] | "\(.id)\t\(.name)"' "$temp_file" 2>/dev/null)
        
        if [[ -z "$result" ]]; then
            print_status "$YELLOW" "No results to display"
            break
        fi
        
        # Add options based on search type
        if [[ "$sel_type" == "recent" ]]; then
            options="Load more"$'\n'"Sort"$'\n'"$result"
        else
            options="$result"$'\n'"Sort"
        fi
        
        # Show results with fzf
        local selected
        selected=$(echo "$options" | fzf \
            --prompt="Select torrent (or option): " \
            --height=80% \
            --layout=reverse \
            --border \
            --header="Use ↑↓ to navigate, Enter to select, Esc to exit" \
            --preview="id=\$(echo {} | cut -f 1); jq --color-output '.[] | select((.id|tostring) == \"'\$id'\")' '$temp_file'" \
            --preview-window=right:50%:wrap)
        
        if [[ -z "$selected" ]]; then
            print_status "$YELLOW" "No selection made. Exiting."
            break
        fi
        
        # Handle special options
        case "$selected" in
            "Load more")
                if load_more_results "$temp_file" "$search_url" $((++page)); then
                    convert_epoch_to_human "$temp_file"
                    preprocess_json_data "$temp_file"
                fi
                continue
                ;;
            "Sort")
                sort_results "$temp_file"
                continue
                ;;
            *)
                break
                ;;
        esac
    done
    
    # Process final selection
    if [[ -n "$selected" && "$selected" != "Load more" && "$selected" != "Sort" ]]; then
        local torrent_id
        torrent_id=$(echo "$selected" | cut -f 1)
        
        print_status "$BLUE" "Processing selected torrent (ID: $torrent_id)..."
        
        local selected_torrent
        selected_torrent=$(jq ".[] | select(.id == \"$torrent_id\")" "$temp_file" 2>/dev/null)
        
        if [[ -n "$selected_torrent" ]]; then
            echo -e "\n${GREEN}Selected Torrent Details:${NC}"
            echo "$selected_torrent" | jq --color-output .
            
            local info_hash
            info_hash=$(echo "$selected_torrent" | jq -r ".info_hash")
            
            if [[ -n "$info_hash" && "$info_hash" != "null" ]]; then
                echo -e "\n${GREEN}Magnet Link:${NC}"
                echo "magnet:?xt=urn:btih:$info_hash"
                
                echo -e "\n${BLUE}You can copy this magnet link to your torrent client.${NC}"
            else
                print_status "$YELLOW" "Warning: No info hash found for this torrent"
            fi
        else
            print_status "$RED" "Error: Could not find selected torrent"
        fi
    fi
    
    # Cleanup
    [[ -f "$temp_file" ]] && rm -f "$temp_file"
    
    print_status "$GREEN" "Script completed successfully!"
}

# ==============================================================================
# SCRIPT EXECUTION
# ==============================================================================

# Handle interruption gracefully
trap 'echo -e "\n${YELLOW}Script interrupted by user.${NC}"; exit 130' INT

# Parse arguments and run main function
parse_arguments "$@"
main "$@"

