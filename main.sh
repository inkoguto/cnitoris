#!/usr/bin/env bash

cni_data=`cat /dev/stdin`

echo $CNI_NETNS >> /tmp/cnitoris_netns.log

# {"bridge":"cnitoris0","cniVersion":"1.0.0","ipMasq":true,"ipam":{"routes":[{"dst":"0.0.0.0/0"}],"subnet":"10.244.0.0/16","type":"host-local"},"isGateway":true,"mtu":1500,"name":"cnitoris","type":"cnitoris"}

mtu=`echo $cni_data | jq .mtu`

get_bridge_name () {
  echo $1 | jq .bridge | tr -d '"'
}

check_bridge() {
  local bridge_name=get_bridge_name $1
  result=$(ip link show dev "$bridge_name" >/dev/null 2>&1 && echo 1 || echo 0)
  echo $result
  return $result
}


create_bridge () {
  if [ "$(check_bridge "$1")" -eq 1 ]; then
    return
  fi
  local bridge_name=get_bridge_name $1 #ai popraw to
  ip link add $bridge_name type bridge || echo "bridge exists\n" >> /tmp/cnitoris.logs
  ip link set dev $bridge_name mtu $mtu
  ip link set dev $bridge_name up
}

create_bridge
