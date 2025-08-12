#!/bin/bash

# ==============================================================================
# Script Name: weazel_bootstrap.sh
# Description: Automates setup tasks including running pre/post scripts, cloning
#              GitHub repositories, and setrting up your lokal
# Author:      Joran Franx
# Contact:     joran.franx@amsterdam.nl
# Created:     August 12, 2025
# Last Updated: August 12, 2025
# Version:     1.0.0
# Usage:       ./weazel_bootstrap.sh
# Features:    - Ensure brew CLI tools are installed from the brew file in the current directory or specify path.
#              - Automatically clone repos based on personal repo files
#              - Set environment variables (e.g., PRE_STEPS_SCRIPT, GITHUB_REPOS_FILE)
#                to override defaults if needed.
#              - Configurable config repo to automate restoring home config files from a config repo
#              - Customization of this flow by detecting pre and post scripts to add personal steps not meant for the crowd
# ==============================================================================

PRE_STEPS_SCRIPT="${HOME}/.bootstrap.pre-steps"

# Run your own custom pre script
if -f "${PRE_STEPS_SCRIPT}"
then
    if -x "${PRE_STEPS_SCRIPT}"
    then
        ./"${PRE_STEPS_SCRIPT}" || {
            echo "Error: ${POST_STEPS_SCRIPT} failed to execute"
            exit 1
          } 
    else
        echo "Error: post script found but it is not executable"
	exit 1
    fi
fi

GIT_DIR="${GIT_DIR:-$HOME/git}"
GITHUB_REPOS_FILE="${GITHUB_REPOS_FILE:-${HOME}/.my_github_repos}"
GENERIC_REPOS_FILE="${GENERIC_REPOS_FILE:-${HOME}/.my_generic_repos}"
BOOTSTRAP_REPO="Naroj/amsterdam-inferior-workstation"
BREW_PATH="${BREW_PATH:-/home/linuxbrew/.linuxbrew/bin}"
BREW_REMOTE_URL="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"
POST_STEPS_SCRIPT="${HOME}/.bootstrap.post-steps"
: "${SYMLINK_CONFIGS:=(
    ".bashrc"
    ".vimrc"
    ".zshrc"
)}"

# Create the git directory if it doesn't exist
if [ ! -d "$GIT_DIR" ]; then
    mkdir -p "$GIT_DIR"
    echo "Created directory: $GIT_DIR"
fi

if ! command -v "${BREW_PATH}/bin/brew" &> /dev/null; then
    if ! command -v brew
    then
        echo "Homebrew not found. Installing Homebrew..."
        /bin/bash -c "$(curl -fsSL ${BREW_REMOTE_URL})"
        if [ $? -eq 0 ]; then
            echo "Homebrew installed successfully"
        else
            echo "Error: Failed to install Homebrew"
            exit 1
	fi
    fi
else
    echo "Homebrew is already installed"
fi

# Check if Homebrew path is in $PATH
if [[ ":$PATH:" == *":$BREW_PATH:"* ]]; then
    echo "Homebrew path ($BREW_PATH) found in \$PATH"
else
    echo "Adding \$BREW_PATH to your \$PATH"
    export PATH="${PATH}:${BREW_PATH}"
fi

# Change to the git directory
cd "$GIT_DIR" || exit 1

# Clone the repository using gh
if ! command -v gh
then
    brew install gh
    if [ $? -ne 0 ]
    then
        echo "Error: Failed to install gh client, can not proceed to clone your repos, exitting.."
	exit 1
    fi
fi

while IFS= read -r gh_repo || [ -n "$gh_repo" ]; do
    # Skip empty lines and comments
    [[ -z "$gh_repo" || "$gh_repo" =~ ^[[:space:]]*# ]] && continue

    repo_name="${gh_repo##*/}"
    target_dir="${GIT_DIR}/${repo_name}"

    # Check if repo already exists
    if [ -d "${target_dir}" ]; then
        echo "Skipping ${gh_repo}: directory ${target_dir} already exists"
        continue
    fi

    if gh repo clone "${gh_repo}" "${target_dir}"; then
        echo "Successfully cloned ${gh_repo} to ${target_dir}"
    else
        echo "Error: Failed to clone ${gh_repo}"
        # Continue to next repo instead of exiting
    fi
done < "${GITHUB_REPOS_FILE}"

# Run your own custom post script
if -f "${POST_STEPS_SCRIPT}"
then
    if -x "${POST_STEPS_SCRIPT}"
    then
        ./"${POST_STEPS_SCRIPT}" || {
            echo "Error: ${POST_STEPS_SCRIPT} failed to execute"
            exit 1
          } 
    else
        echo "Error: post script found but it is not executable"
	exit 1
    fi
fi
