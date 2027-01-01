config system admin
    edit admin
        set password "${password}"
    next
end
config system interface
%{ for nic in interfaces ~}
    edit "port${nic.device_index + 1}"
        set vdom "root"
        set mode dhcp
        set defaultgw ${nic.dhcp_default_gateway ? "enable" : "disable"}
%{ if length(nic.allow_access) > 0 ~}
        set allowaccess ${join(" ", nic.allow_access)}
%{ else ~}
        unset allowaccess
%{ endif ~}
    next
%{ endfor ~}
end
