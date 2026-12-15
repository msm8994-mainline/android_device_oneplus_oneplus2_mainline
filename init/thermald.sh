#!/vendor/bin/sh
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# CPU core limits of the stock thermal-engine and msm_thermal: the A57s
# offline while the skin is hot, cores 1-7 offline from 105 C on the CPUs,
# cores 2-7 offline from 127 C on the PMIC.

C=/sys/devices/system/cpu
cpu_temps=
for z in /sys/class/thermal/thermal_zone*; do
    case "$(cat $z/type)" in
    cpu*-thermal) cpu_temps="$cpu_temps $z/temp" ;;
    quiet-therm) skin=$z/temp ;;
    pm8994-thermal) pmic=$z/temp ;;
    esac
done

# Without the zones there is nothing to go by: fail, and let init retry
if [ -z "$cpu_temps" ] || [ -z "$skin" ] || [ -z "$pmic" ]; then
    echo "oneplus2_thermald: no CPU, skin or PMIC thermal zones" > /dev/kmsg
    sleep 5
    exit 1
fi

skin_hot=0      # quiet_therm 45 C, clears at 42 C: cpu4-7 offline
cpu_hot=0       # any CPU 105 C, clears at 65 C: cpu1-7 offline
pmic_hot=0      # PMIC 127 C, clears at 123 C: cpu2-7 offline

while :; do
    t=0
    for f in $cpu_temps; do
        v=$(cat $f)
        [ "$v" -gt $t ] && t=$v
    done
    s=$(cat $skin 2>/dev/null || echo 0)
    p=$(cat $pmic 2>/dev/null || echo 0)

    if [ $s -ge 45000 ]; then skin_hot=1
    elif [ $s -le 42000 ]; then skin_hot=0
    fi
    if [ $t -ge 105000 ]; then cpu_hot=1
    elif [ $t -le 65000 ]; then cpu_hot=0
    fi
    if [ $p -ge 127000 ]; then pmic_hot=1
    elif [ $p -le 123000 ]; then pmic_hot=0
    fi

    for c in 1 2 3 4 5 6 7; do
        v=1
        [ $cpu_hot = 1 ] && v=0
        [ $pmic_hot = 1 ] && [ $c -ge 2 ] && v=0
        [ $skin_hot = 1 ] && [ $c -ge 4 ] && v=0
        [ "$(cat $C/cpu$c/online)" != $v ] && echo $v > $C/cpu$c/online
    done

    sleep 1
done
