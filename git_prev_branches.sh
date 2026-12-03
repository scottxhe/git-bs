#! /bin/bash

git_branch_line() {
	# Direction
	DIR=$1

	if [ ! -d .git ]; then
		cd ..
		if [ ! -d .git ]; then
		 echo 'no .git directory'
		 return
		fi
	fi

	if [ -z "$MAX_PREV_BRANCHES" ]; then
		MAX_PREV_BRANCHES=30
	fi

	if [ -z "$DIR" ]; then
		DIR=1
	fi

	if [ $DIR -eq 2 ]; then
	 echo -n 0 > .git_line
	fi

	if [ -a .git_line ]; then
		LINE=$(cat .git_line)
	else 
		LINE=0
	fi

	BRANCHES_TOTAL=$(git --no-pager reflog | grep -oP  '(?<=from\s).+(?=\sto)' | cat -n | sort -uk2 | sort -n | cut -f2- | head -n "$MAX_PREV_BRANCHES" | grep -v `git branch --show-current` | wc -l)

	set_line

	# Output the line
	while (true); do
		if [ $DIR -eq 3 ]; then
	 		BR=$(git branch --show-current)	
			break
		fi

		BR=$(git --no-pager reflog | grep -oP  '(?<=from\s).+(?=\sto)' | cat -n | sort -uk2 | sort -n | cut -f2- | head -n "$MAX_PREV_BRANCHES" | grep -v `git branch --show-current` | sed -n ${LINE}p)

		# Only pick an existing branch
		git br -l "$BR" | grep -q "$BR"

		if [ "$?" -eq 0 ]; then
			break		
		else
			set_line
		fi 
	done

	# Record the output line
	echo -n $LINE > .git_line 

	READLINE_LINE_TOKENS=( $READLINE_LINE )
	READLINE_LINE_INDEX_LAST=$((${#READLINE_LINE_TOKENS[@]} - 1))
	READLINE_LINE_LAST_TOKEN_VALUE=${READLINE_LINE_TOKENS[$READLINE_LINE_INDEX_LAST]}

	#echo $READLINE_LINE_INDEX_LAST > .debug
	#echo $READLINE_LINE_LAST_TOKEN_VALUE >> .debug

	# Check if it is or was a valid branch or commit
	git rev-parse --verify "$READLINE_LINE_LAST_TOKEN_VALUE" &> /dev/null

	if [ "$?" -eq 0 ]; then
		READLINE_LINE=""

		for (( i=0; i<$(($READLINE_LINE_INDEX_LAST - 0)); i++ )); do
			READLINE_LINE="${READLINE_LINE}${READLINE_LINE_TOKENS[$i]} "
		done

		#echo "$READLINE_LINE" >> .debug
	fi

	READLINE_LINE="${READLINE_LINE}$BR"
	READLINE_POINT="${#READLINE_LINE}" 
}

set_line() {
	# Go backward
    if [ $DIR -eq 0 ]; then
	
		# Go to the last line when traversing downstream from line 1	
		if [ $LINE -le 1 ]; then
			LINE=1
		else
			LINE=$(($LINE - 1))	
		fi
	# Go forward
	else
		# Go to the first line when traversing upstream from the last line
		if [ "$LINE" -ge "$BRANCHES_TOTAL" ]; then
			LINE=$BRANCHES_TOTAL
		else
			LINE=$(($LINE + 1))	
		fi
	fi
}

bind -x '"\ej": "git_branch_line"'
bind -x '"\ek": "git_branch_line 0"'
bind -x '"\el": "git_branch_line 2"'
bind -x '"\eh": "git_branch_line 3"'
