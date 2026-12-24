function ufw -d "UFW wrapper with open and close shortcuts"
    switch "$argv[1]"
        case open
            if test (count $argv) -lt 2
                echo "Usage:   ufw open <port> [comment]"
                echo "Example: ufw open 4747"
                echo "         ufw open 8080/tcp"
                return 1
            end
            set -l port $argv[2]
            set -l comment $argv[3..-1]
            if test -z "$comment"
                set comment "Port $port"
            end
            sudo /usr/bin/ufw allow $port comment "$comment"
        case close
            if test (count $argv) -lt 2
                echo "Usage:   ufw close <port>"
                echo "Example: ufw close 4747"
                return 1
            end
            set -l port $argv[2]
            sudo /usr/bin/ufw delete allow $port >/dev/null 2>&1
            set -l clean_port (string replace -r '/.*' '' $port)
            set -l rules (sudo /usr/bin/ufw status numbered | string match -r "\[\s*([0-9]+)\].*\b$clean_port(/tcp|/udp)?\b" | string match -r '^[0-9]+$')
            for r in (printf "%s\n" $rules | sort -rn)
                echo "y" | sudo /usr/bin/ufw delete $r >/dev/null 2>&1
            end
            echo "Closed port $port in UFW."
        case '*'
            sudo /usr/bin/ufw $argv
    end
end
