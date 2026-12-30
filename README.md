# Termux Command Suggestions

A Termux script that lets Termux suggest your aliases and functions saved in your `.bashrc` file, using the `command_not_found_handle()`.

## Features

- Customizable settings in the script (Colors, filters, max aliases, etc. )
- View all your functions and aliases by typing `myshortcuts` or filter by name with `my shortcuts (name)` (e.g `myshortcuts pkg` would show any alias or function that starts with `pkg`)
- Typos in your aliases or functions now recommend them before command not found recommends packages.
  
## Installation

1. Download [`command-suggestions.sh`](https://github.com/julez122/termux-command-suggestions/releases/download/1.0.0/command-suggestions.sh) on your phone. Keep it in Android's usual Downloads folder.
2. If you have not allowed Termux to access your phone's storage, run `termux-setup-storage`.
3. Open Termux and run
    ```shell
    bash ~/storage/downloads/command-suggestions.sh --install
    ```
   This backups your .bashrc file as `.bashrc.before-suggestions.XXXXXX` in `$HOME`.
4. To activate it, open a new session and run:
   ```shell
   source ~/.config/bash/command-suggestions.sh
   ```
5. Done. 

To test if the script works, enter `myshortcuts` in Termux. If the installation was successful, Termux should display a list of your aliases and functions.

**Example output:**

```shell
~ $ sd
No command sd found, did you mean:
  Alias    st
  Alias    stall
  Alias    stup
  Function sttar
  Function stzip

The program sd is not installed. Install it by executing:
  pkg install sd
```

The script is saved in the `~/.config/bash/` folder in Termux main directory if you use a built-in file explorer text editor. If you have changed anything in the script, save it, open Termux and run `source ~/.config/bash/command-suggestions.sh` again.

The script survives exiting Termux and force-stopping Termux. You do not need to install it again after the first install.
