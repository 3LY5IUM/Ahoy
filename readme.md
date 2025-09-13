# Ahoy

**Your Command-Line Interface for The Pirate Bay.**

Ahoy is a powerful, terminal-based tool that leverages `fzf`, `jq`, and `curl` to provide a fast and interactive way to search, browse, and retrieve magnet links from The Pirate Bay without ever leaving your shell.

-----

## Legal Disclaimer and Warning

**This project is intended for educational and research purposes only.** The author does not condone piracy or the illegal downloading of copyrighted content. The use of this script is at your own risk.

You are solely responsible for your actions and for complying with the laws and regulations of your jurisdiction. The developers of this script assume no liability for any misuse of this tool or for any copyright infringement committed by its users.

**By using this script, you acknowledge and agree to these terms.**

-----

## Features

  * **Interactive TUI**: Utilizes `fzf` for a smooth, fuzzy-search-driven user experience.
  * **Multiple Search Modes**: Choose between a direct `search`, browsing the `top100` torrents by category, or viewing `recent` uploads.
  * **Advanced Filtering**: Filter results by a comprehensive list of categories.
  * **Dynamic Sorting**: Sort results on-the-fly by seeders, size, or date.
  * **Real-time Preview**: Instantly view detailed torrent information (size, seeders, leechers, uploader, date) in a preview pane.
  * **Pagination**: Seamlessly load more results for `recent` torrents without restarting the search.
  * **Dependency Checker**: Built-in command to verify that all required tools are installed.
  * **Clean Output**: Automatically formats data for readability, converting timestamps and file sizes into human-readable formats.

-----

## Demo

The workflow is simple and intuitive. Navigate menus with arrow keys, make selections with Enter, and exit at any time with `Ctrl+C` or `Esc`.

```bash
# Example of the main result browser interface
# (Left: Main list | Right: Preview pane)
#
> Select torrent (or option):
  Sort
  4839281  Ubuntu 24.04.1 LTS (Noble Numbat)
  9482713  Linux Mint 22 'Wilma' - Cinnamon
  3821948  Arch Linux 2025.09.01                <--
  1938264  Fedora Workstation 42 Live
  2837492  Debian 13 'Trixie' Netinstall
  1836482  Kali Linux 2025.3 Installer
--------------------------------------------------------------------------------
{                                             | {
  "id": "3821948",                             |   "id": "3821948",
  "name": "Arch Linux 2025.09.01",             |   "name": "Arch Linux 2025.09.01",
  "info_hash": "...",                          |   "info_hash": "B4B5E22635B85567784320BF832813A535442436",
  "leechers": "312",                           |   "leechers": "312",
  "seeders": "2845",                           |   "seeders": "2845",
  "num_files": "1",                            |   "num_files": "1",
  "size": "987.4 MB",                          |   "size": "987.4 MB",
  "username": "trusted_user",                  |   "username": "trusted_user",
  "added": "2025 Sep Sun 11:30",               |   "added": "2025 Sep Sun 11:30",
  "status": "vip",                             |   "status": "vip",
  "category": "Application_UNIX",              |   "category": "Application_UNIX"
}                                             | }
```

-----

## Requirements

This script requires the following command-line tools to be installed and available in your system's `PATH`.

  * **`jq`**: A lightweight and flexible command-line JSON processor.
  * **`fzf`**: A general-purpose command-line fuzzy finder.
  * **`curl`**: A tool for transferring data from or to a server.
  * **`gdate`**: GNU `date`. On macOS, this is installed with `coreutils`. On Linux, the standard `date` command usually suffices (you may need to change `gdate` to `date` in the script).

### Dependency Installation

**On macOS (using Homebrew):**

```bash
brew install jq fzf coreutils
```

**On Debian/Ubuntu (using APT):**

```bash
sudo apt update
sudo apt install jq fzf curl
```

**On Arch Linux (using Pacman):**

```bash
sudo pacman -Syu jq fzf curl
```

-----

## Installation

Assuming your script file is named `ahoy.sh`:

1.  **Clone the repository:**

    ```bash
    git clone https://<your-repo-url>/Ahoy.git
    cd Ahoy
    ```

2.  **Make the script executable:**

    ```bash
    chmod +x ahoy.sh
    ```

3.  **Optional: Add to your PATH.** For easy access, you can move the script to a directory in your `PATH`, such as `/usr/local/bin`.

    ```bash
    sudo mv ahoy.sh /usr/local/bin/ahoy
    ```

-----

## Usage

Run the script without any arguments to start the interactive session.

```bash
./ahoy.sh
```

Or, if you added it to your `PATH`:

```bash
ahoy
```

### Command-Line Options

| Option         | Alias | Description                              |
| -------------- | ----- | ---------------------------------------- |
| `--help`       | `-h`  | Display the detailed help message.       |
| `--version`    | `-v`  | Show the script version.                 |
| `--check-deps` | `-c`  | Check if all dependencies are installed. |
| `--no-color`   |       | Disable colored output.                  |

### Interactive Workflow

1.  **Launch**: The script first checks for dependencies and site reachability.
2.  **Select Search Type**: Choose whether you want to `search`, browse `top100`, or see `recent` torrents.
3.  **Select Category**: (For `search` and `top100`) Filter the results by a specific category. Select `All` for a general search.
4.  **Enter Query**: (For `search`) Type your search term.
5.  **Browse Results**: Use the `fzf` interface to navigate the list. The preview pane on the right shows details for the highlighted torrent.
6.  **Take Action**:
      * **Select a torrent** (press `Enter`) to finalize your choice, print its details, and get the magnet link.
      * **Select `Sort`** to re-order the current results.
      * **Select `Load more`** (in `recent` mode) to fetch the next page of results.
7.  **Exit**: Press `Esc` or `Ctrl+C` at any time to exit the script.
