
package require Tk

namespace eval BuildManager {
    variable projectDir ""
    variable sourceFiles {}
    variable includeDirs {}

    # Select project folder
    proc chooseProject {} {
        variable projectDir

        set dir [tk_chooseDirectory \
            -title "Select Project Folder"]

        if {$dir ne ""} {
            set projectDir $dir
            .project configure -text $dir

            .sources delete 0 end
            scanSources
        }
    }

    # Scan C and C++ source files
    proc scanSources {} {
        variable projectDir
        variable sourceFiles

        if {$projectDir eq ""} {
            tk_messageBox -message \
                "Please select a project folder first."
            return
        }

        if {![file isdirectory $projectDir]} {
            tk_messageBox -icon error -message \
                "Project folder does not exist."
            return
        }

        set sourceFiles {}

        set patterns {
            *.c *.C
            *.cpp *.CPP
            *.cc *.CC
            *.cxx *.CXX
        }

        foreach pattern $patterns {
            foreach f [glob -nocomplain -directory $projectDir \
                    -types f -- $pattern] {

                if {[lsearch -exact $sourceFiles $f] == -1} {
                    lappend sourceFiles $f
                }
            }
        }

        .sources delete 0 end

        foreach f $sourceFiles {
            .sources insert end [file tail $f]
        }

        .log insert end "\n--- SOURCE FILE SCAN ---\n"
        .log insert end "Project: $projectDir\n"

        foreach f $sourceFiles {
            .log insert end "Found: [file tail $f]\n"
        }

        set count [llength $sourceFiles]

        .status configure \
            -text "$count source file(s) found."

        .log see end
    }

    # Add dependency/include folder
    proc addInclude {} {
        variable includeDirs

        set dir [tk_chooseDirectory \
            -title "Select Include Folder"]

        if {$dir ne ""} {
            if {[lsearch -exact $includeDirs $dir] == -1} {
                lappend includeDirs $dir
                .includes insert end $dir
                .status configure -text "Include folder added."
            }
        }
    }

    # Build project
    proc buildProject {} {
        variable projectDir
        variable sourceFiles
        variable includeDirs

        if {$projectDir eq ""} {
            tk_messageBox -message \
                "Select a project folder first."
            return
        }

        if {[llength $sourceFiles] == 0} {
            scanSources
        }

        if {[llength $sourceFiles] == 0} {
            tk_messageBox -icon warning -message \
                "No C or C++ source files found."
            return
        }

        # Select compiler
        set hasCpp 0

        foreach f $sourceFiles {
            set ext [string tolower [file extension $f]]

            if {$ext in {.cpp .cc .cxx}} {
                set hasCpp 1
            }
        }

        if {$hasCpp} {
            set compiler [auto_execok g++]
        } else {
            set compiler [auto_execok gcc]
        }

        if {$compiler eq ""} {
            tk_messageBox -icon error -message \
                "Compiler not found. Install MinGW-w64 and add it to PATH."
            return
        }

        # Prepare compilation command
        set command [list {*}$compiler]

        foreach dir $includeDirs {
            lappend command "-I$dir"
        }

        foreach f $sourceFiles {
            lappend command $f
        }

        set output [file join $projectDir program.exe]

        lappend command -o $output

        .log insert end "\n============================\n"
        .log insert end "BUILD STARTED\n"
        .log insert end "Compiler: $compiler\n"
        .log insert end "Output: $output\n"

        .log see end

        update

        # Execute compiler
        if {[catch {
            exec {*}$command 2>@1
        } result]} {

            .log insert end "\nBUILD FAILED!\n"
            .log insert end "$result\n"
            .status configure -text "Build failed."

            tk_messageBox -icon error -message \
                "Build failed. Check the Build Log."

        } else {

            .log insert end "\nBUILD SUCCESSFUL!\n"

            if {$result ne ""} {
                .log insert end "$result\n"
            }

            .status configure -text "Build successful."

            tk_messageBox -icon info -message \
                "Project built successfully!"
        }

        .log see end
    }

    # Run compiled program
    proc runProject {} {
        variable projectDir

        if {$projectDir eq ""} {
            tk_messageBox -message \
                "Select a project folder first."
            return
        }

        set output [file join $projectDir program.exe]

        if {![file exists $output]} {
            tk_messageBox -message \
                "Build the project first."
            return
        }

        .log insert end "\n--- RUNNING PROGRAM ---\n"
        .log see end

        update

        if {[catch {
            exec $output 2>@1
        } result]} {

            .log insert end "Execution error:\n$result\n"
            .status configure -text "Execution failed."

        } else {

            .log insert end "$result\n"
            .status configure -text "Program executed."

        }

        .log see end
    }

    # Clean generated output
    proc cleanProject {} {
        variable projectDir

        if {$projectDir eq ""} {
            tk_messageBox -message \
                "Select a project folder first."
            return
        }

        set output [file join $projectDir program.exe]

        if {[file exists $output]} {
            file delete -force $output
        }

        .log delete 1.0 end

        .status configure -text "Build files cleaned."

        tk_messageBox -message \
            "Generated program.exe removed successfully."
    }
}

# Main application window
wm title . "Tcl-Based Build System and Dependency Manager"
wm geometry . 950x750
wm minsize . 750 600

# Heading
ttk::style configure Heading.TLabel \
    -font {Arial 20 bold}

ttk::label .heading \
    -text "TCL-BASED BUILD SYSTEM" \
    -style Heading.TLabel

pack .heading -pady 15

# Project selection
ttk::button .browse \
    -text "Select Project Folder" \
    -command BuildManager::chooseProject

pack .browse -pady 5

ttk::label .project \
    -text "No project selected" \
    -wraplength 850

pack .project -pady 5

# Source scanning
ttk::button .scan \
    -text "Scan Source Files" \
    -command BuildManager::scanSources

pack .scan -pady 5

ttk::label .sourceTitle \
    -text "Detected Source Files"

pack .sourceTitle -pady 3

listbox .sources \
    -height 6 \
    -width 100

pack .sources -padx 15 -pady 5 -fill x

# Dependency selection
ttk::button .add \
    -text "Add Dependency / Include Folder" \
    -command BuildManager::addInclude

pack .add -pady 5

listbox .includes \
    -height 4 \
    -width 100

pack .includes -padx 15 -pady 5 -fill x

# Main buttons
ttk::frame .buttons

pack .buttons -pady 12

ttk::button .buttons.build \
    -text "Build Project" \
    -command BuildManager::buildProject

ttk::button .buttons.run \
    -text "Run Program" \
    -command BuildManager::runProject

ttk::button .buttons.clean \
    -text "Clean Output" \
    -command BuildManager::cleanProject

pack .buttons.build .buttons.run .buttons.clean \
    -side left -padx 12

# Build log
ttk::label .logTitle \
    -text "Build Log"

pack .logTitle -pady 5

text .log \
    -height 12 \
    -width 100 \
    -wrap word

pack .log -padx 15 -pady 5 -fill both -expand 1

# Status bar
ttk::label .status \
    -text "Ready" \
    -relief sunken \
    -anchor w

pack .status -side bottom -fill x -pady 5

# Startup message
.log insert end "Tcl-Based Build System initialized successfully.\n"
.log insert end "Select a project folder to begin.\n"
