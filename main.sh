#!/usr/bin/env bash

exec 3>&1
exec > /tmp/cnitoris_output.log 2>&1

cni_data=`cat /dev/stdin`

which jq &>/dev/null || exit 1

echo $CNI_NETNS >> /tmp/cnitoris_netns.log

# {"bridge":"cnitoris0","cniVersion":"1.0.0","ipMasq":true,"ipam":{"routes":[{"dst":"0.0.0.0/0"}],"subnet":"10.244.0.0/16","type":"host-local"},"isGateway":true,"mtu":1500,"name":"cnitoris","type":"cnitoris"}

mtu=`echo $cni_data | jq .mtu`

save_ip() {
  echo $1 >> /tmp/cnitoris_ips
}

get_ip () {
  last_octet=`echo "$RANDOM % 254" | bc`
  while [[ `cat /tmp/cnitoris_ips  | grep $last_octet` ]]; do
    last_octet=`echo "$RANDOM % 254" | bc`  
  done
  save_ip $last_octet
  echo $last_octet
}

get_bridge_name () {
  echo $1 | jq .bridge | tr -d '"'
}

check_bridge() {
  local bridge_name=$(get_bridge_name "$1")
  result=$(ip link show dev "$bridge_name" >/dev/null 2>&1 && echo 1 || echo 0)
  echo $result
}

create_bridge () {
  if [ $(check_bridge "$1") -eq 1 ]; then
    return
  fi
  local bridge_name=$(get_bridge_name "$1")
  ip link add $bridge_name type bridge || echo "bridge exists\n" >> /tmp/cnitoris.logs
  ip link set dev $bridge_name mtu $mtu
  ip link set dev $bridge_name up
  ip a add 10.150.0.1/24 dev $bridge_name
}

create_veth () {
  host_veth_name="veth-${CNI_CONTAINERID:0:10}"
  guest_veth_name="vguest-${CNI_CONTAINERID:0:8}"
  IFS="/" read -r -a netns <<< $CNI_NETNS
  netns_name="${netns[-1]}"
  ip_addr=$(get_ip)
  ip link add $host_veth_name type veth peer name $guest_veth_name
  ip link set $host_veth_name master $(get_bridge_name "$1")
  ip link set $host_veth_name up
  ip link set $guest_veth_name netns $CNI_NETNS
  nsenter --net=$CNI_NETNS -- bash -c "
        ip link set lo up
        ip link set dev $guest_veth_name name $CNI_IFNAME
        ip a add 10.150.0.$ip_addr/24 dev $CNI_IFNAME
        ip link set dev $CNI_IFNAME up
  "
}

delete_veth () {
  host_veth_name="veth-${CNI_CONTAINERID:0:10}"
  
  nsenter --net=$CNI_NETNS -- bash -c "
    ip link del dev $CNI_IFNAME
  "
  
  if ip link show "$host_veth_name" >/dev/null 2>&1; then
    ip link del "$host_veth_name"
  fi
}

if [[ "$CNI_COMMAND" == "ADD" ]]; then
  create_bridge "$cni_data"
  create_veth "$cni_data"
cat << EOF >&3
{
  "cniVersion": "$(echo $cni_data | jq .cniVersion | tr -d "\"")",
  "interfaces": [
    {
      "name": "${CNI_IFNAME}",
      "sandbox": "${CNI_NETNS}"
    }
  ],
  "ips": [
    {
      "interface": 0,
      "address": "10.150.0.${ip_addr}/24",
      "gateway": "10.150.0.1"
    }
  ]
}
EOF
fi

if [[ "$CNI_COMMAND" == "DEL" ]]; then
  delete_veth
fi

if [[ "CNI_COMMAND" == "VERSION" ]]; then
cat << EOF >&3
{
  "cniVersion": "1.0.0",
  "supportedVersions": ["1.0.0"]
}
EOF
fi
