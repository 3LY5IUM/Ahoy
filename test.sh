declare -a new_dates
while read -r obj; do
    new_dates+=( "$(gdate --date="@$obj" +"%G %b %a %T")" )
done < <(jq -r '.[] | .added' tem.json)

tmpfile=$(mktemp)
i=0
jq -c '.[]' tem.json | while read -r obj; do
    new_date="${new_dates[$i]}"
    echo "$obj" | jq --arg date "$new_date" '.added = $date'
    ((i++))
done | jq -s '.' > "$tmpfile" && mv "$tmpfile" tem.json

