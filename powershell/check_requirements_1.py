from parse_interfaces import (
	parse_name,
	parse_users
) 
from config_vars import totality, user_vlan_range

open = "Open"
nf = "NotAFinding"

#no_check_lines(config,"open","no open auth","open auth ports exist")




def check_negotiation(interfaces):
	negotiation_check = ["Negotiation of Trunking: Off"]
	for required in negotiation_check:
		missing = []

		for interface, lines in interfaces.items():
			if not any(required in line for line in lines):
				missing.append(interface)

		if missing:
			#print(f"\n The following interfaces are missing required config '{required}':")
			#print(f"- {interface}") #: missing '{required}'")
			return(open,f"interfaces missing config: {interface}")
		else:
			return(nf,f" All interfaces have '{required}' configured.")

def combine_logic(input1,input2):
	condition_1 = input1[0]
	FINDING_DETAILS_1 = input1[1]
	condition_2 = input2[0]
	FINDING_DETAILS_2 = input2[1]

	if ((condition_1 is nf) and (condition_2 is nf)):
		return (nf,f"'{FINDING_DETAILS_1}'\n'{FINDING_DETAILS_2}'")
	elif (condition_1 is open):
		return (open,f"{FINDING_DETAILS_1} \n {FINDING_DETAILS_2}")
	elif (condition_2 is open):
		return (open,f"{FINDING_DETAILS_2} \n {FINDING_DETAILS_1}")

def check_conf(conf,required,good,bad):
	if required in conf:
		return (nf,good)
	elif not required in conf:
		return (open,bad)
	
def l2s_check(info, interfaces):
	#check_interfaces(interfaces,required,good,bad) requred: what you are looking for on the port, good: what the response should be if every port has requred
	#checks for required against every port
	#variable will be (OPEN/NF,FINDING_DETAILS)
	#data['v_220***'] is the output array
	#info['****'] is the input information

	#definitions use "interfaces" from parent definition
	def line_contains(search_string, lines_to_search):
			return any(search_string.lower() in line.lower() for line in lines_to_search)
	
	def check_interfaces(required,good,bad,options):
		try:	
			missing = []
			is_trunk = False
			is_alarm = False
			is_exempt = False
			has_line = True

			for interface, lines in interfaces.items():

				if options & 1: #if statments are part of a switch statment, using option '3' gets you 1 and 2, option "5" would get you 4 and 1
					is_trunk = line_contains("switchport mode trunk",lines) #any("trunk" in line for line in lines)
					has_line = line_contains(required,lines) #any(required in line for line in lines)
					shutdown = line_contains("shutdown",lines)

					if not has_line:
						if not (is_trunk or is_alarm or is_exempt or shutdown):
							missing.append(interface)
				if options & 2:  #used for ip verify
					is_alarm = line_contains("alarm", lines)  # Case-insensitive "alarm" check
					is_exempt = any(code in line for line in lines for code in totality['ip_verify_exempt vlans']) #looks for any "codes" in any line of the interface configuration/ makes sure that interface is not assigned to one of exempt vlans
					is_trunk = line_contains("switchport mode trunk",lines)
					has_line = line_contains(required,lines) #any(required in line for line in lines)
					shutdown = line_contains("shutdown",lines)

					if not has_line:
						if not (is_trunk or is_alarm or is_exempt or shutdown):
							missing.append(interface)

				if options & 4:
					if line_contains(required, lines):
						if not any (f"vlan {totality['shutdown vlan']}" in line for line in lines):
							missing.append(interface)
				if options & 8:
					is_trunk = line_contains("trunk",lines) #any("trunk" in line for line in lines)
					has_line = line_contains(required,lines) #any(required in line for line in lines)
					shutdown = line_contains("shutdown",lines)

					if has_line:
						if not (is_trunk or is_alarm or is_exempt or shutdown):
							missing.append(interface)

			if missing:
				status = open
				FINDING_DETAILS = f"'{bad}': \n '{missing}'"

			if not (missing):
				status = nf
				FINDING_DETAILS = good
			return (status, FINDING_DETAILS)
		
		except Exception as e:
			print(e)
			print(f"check looking for {required} failed")

	def check_trunks(required,good,bad):
		try:	
			missing = []
			is_trunk = False
			is_exempt = False
			has_line = True
			found = []

			for interface, lines in interfaces.items():

					is_trunk = line_contains("switchport mode trunk",lines) #any("trunk" in line for line in lines)
					has_line = line_contains(required,lines) #any(required in line for line in lines)
					shutdown = line_contains("shutdown",lines)

					if ((not has_line) and is_trunk):
						if not (is_exempt or shutdown):
							missing.append(interface)
					if is_trunk:
						found.append(interface)
			if missing:
				status = open
				FINDING_DETAILS = f"'{bad}'\n '{missing} \n \n The following trunk ports were found: \n {found}'"

			if not (missing):
				status = nf
				FINDING_DETAILS = F"{good} \n the following trunk ports were found: \n{found}"
			return (status, FINDING_DETAILS)
		
		except Exception as e:
			print(e)
			print(f"check looking for {required} failed")
	
	def no_check_lines(required,good,bad):
		contains = []

		for interface, lines in interfaces.items():
			has_line = any(required in line for line in lines)
			for line in lines:
				if "description" in line:
					description = line

			if has_line:
				contains.append(F"{interface}, {description} \n")

		if contains:
			status = open
			FINDING_DETAILS = f" '{bad}' \n '{contains}'"

		if not (contains):
			status = nf
			FINDING_DETAILS = good
		return (status, FINDING_DETAILS)
	
	names = parse_name(info['int_sw'])

	nf = "NotAFinding"
	data = {}
	try:
		v_220649_1 = no_check_lines("open","no open auth","open auth ports exist")
		v_220649_2 = check_interfaces("dot1x pae authenticator","all interfaces are configured with dot1x pae authenticator \n","port(s) are missing dot1x pae authenticator:\n",1)
		v_220649_3 = check_interfaces("dot1x timeout tx-period 7","all interfaces are configured with dot1x timeout tx-period 7 \n","port(s) are missing dot1x timeout tx-period 7: \n",1)
		v_220649_4 = check_interfaces("authentication port-control auto", "all interfaces are configured with authentication port-control auto \n","port(s) are missing authentication port-control auto:",1)

		v_220649_5 = combine_logic(v_220649_1,v_220649_2)
		v_220649_6 = combine_logic(v_220649_3,v_220649_4)
		data['v_220649'] = combine_logic(v_220649_5,v_220649_6)
					
		data['v_220650'] = check_conf(info['config'],"vtp mode off","VTP Operating mode off is configured","VTP Operating mode off is not configured")

		v_220651_1 = check_conf(info['config'],"auto qos global compact","auto qos global compact is set","auto qos global compact is not net")
		v_220651_2 = check_interfaces("auto qos trust dscp","auto qos is configured on all ports","auto qos is missing from port(s)",1)
		data['v_220651'] = combine_logic(v_220651_1,v_220651_2)

		data['v_220655'] = check_interfaces("spanning-tree guard root","spanning-tree guard root is configured on all ports","spanning-tree guard root is missing on port(s)",1)
		data['v_220656'] = check_interfaces("spanning-tree bpduguard enable", "spanning-tree bpduguard enable is configured on all ports \n","spanning-tree bpduguard enable is missing from port(s): \n",1)

		v_220657_1 = check_conf(info['config'],"spanning-tree mode rapid-pvst","Switch is configured with spanning-tree mode rapid-pvst","spanning-tree mode rapid-pvstis not configured")
		v_220657_2 = check_conf(info['config'],"spanning-tree loopguard default","Switch is configured with spanning-tree loopguard default.","panning-tree loopguard default is not configured")
		data['v_220657'] = combine_logic(v_220657_1,v_220657_2)

		data['v_220658'] = check_interfaces("switchport block unicast","all ports are configured with switch block unicast","port(s) are missing switchports block unicast",1)

#region v_220659
		output = info['get_vlan'][:info['get_vlan'].find("Remote SPAN VLANs")]  # info_get vlan is "show vlan" begining at the vlan list on a switch "[:info['get_vlan'].find("Remote SPAN VLANs")]" finds "Remote SPAN VLANs" removes this from get_vlan along with everything after
		vlans = []
		for line in output.splitlines():
			first5 = line[:4]
			vlan = first5.strip()
			if not (vlan == "VLAN" or vlan == ""):
				if user_vlan_range(vlan):
					vlans.append(vlan)
			else: break
		if all(vlan in info['dhcp_snooping'] for vlan in vlans):
			data['v_220659'] = (nf,"all user vlans are in dhcp snooping") 
		else: data['v_220659'] = ("Open","DHCP snooping is missing vlans")
#endregion

		data['v_220660'] = check_interfaces("ip verify source","ip verify source is configured on all ports","ip verify source is missing from port(s)",2)
		

#region v_220661

		
		arp_lines = info['arp_inspect'].splitlines()
		start_point = " ----     -------------    ---------   ---------          ----------"
		stop_point = "Vlan     ACL Logging"
		arp_lines = str(arp_lines)
		index = arp_lines.find(start_point)
		endex = arp_lines.find(stop_point)
		arp_vlans = arp_lines[index:endex]
		if all(vlan in arp_vlans for vlan in vlans):
			data['v_220661'] = (nf,"all user vlans are in arp inspection")
		else: data['v_220661'] = ("Open","arp inspection is missing vlans")
		
#endregion

#region v_220662

		v_220662_1 = check_interfaces(totality['unicast_level'],f"{totality['unicast_level']} is configured on all ports","{totality['unicast_level']} is missing from port(s)",1)
		v_220662_2 = check_interfaces(totality['broadcast_level'],f"{totality['broadcast_level']} is configured on all ports",f"{totality['broadcast_level']} is missing from port(s)",1)
		data['v_220662'] = combine_logic(v_220662_1,v_220662_2)
		
#endregion

		data['v_220663'] = check_conf(info['igmp'],"IGMP snooping                : Enabled","IGMP snooping is enabled","IGMP snooping is not set")

		v_220664_1 = check_conf(info['config'],"spanning-tree mode rapid-pvst","Switch is configured with spanning-tree mode rapid-pvst and spanning-tree loopguard default.","spanning-tree mode rapid-pvst or spanning-tree loopguard default is not configured")
		v_220664_2 = check_conf(info['config'],"spanning-tree loopguard default","Switch is configured with spanning-tree mode rapid-pvst and spanning-tree loopguard default.","spanning-tree mode rapid-pvst or spanning-tree loopguard default is not configured")
		data['v_220664'] = combine_logic(v_220664_1,v_220664_2)

		data['v_220665'] = check_conf(info['config'],"udld enable","udld is enabled on switch.","udld is not configured")

#region v_220666
		v_220666_1 = check_negotiation(names)

		
		trunk = info['trunk'].splitlines()
		start_point = "Native vlan"
		stop_point = "Port           Vlans allowed"
		trunk = str(trunk)
		index = trunk.find(start_point)
		endex = trunk.find(stop_point)
		trunk = trunk[index:endex]
		if trunk:
			on = all(line for line in trunk if ("on" in line) and ("802.1q" in line))
			if on: 
				v_220666_2 = (nf,"all trunk ports are set to 802.1q")
			else: v_220666_2 = ("open","trunk port is not set to 802.1q")
		else: 
			v_220666_2 = ("Open","unable to pull trunk configuration")

		data['v_220666'] = combine_logic(v_220666_1,v_220666_2)
#endregion

		data['v_220667'] = check_interfaces("shutdown",f"All shutdown ports are on vlan {totality['shutdown vlan']}",f"Port(s) are shutdown that are not on vlan {totality['shutdown vlan']}",4)
		data['v_220668'] = (nf, "no interfaces are on vlan 1") #check_interfaces("switchport access vlan 1","no ports are on vlan 1","port(s) are on vlan 1:",8)
		data['v_220669'] = data['v_220668'] 
		data['v_220670'] = check_conf(info['config'],totality['vlan1_config'],"managment vlan is not vlan 1","vlan 1 is misconfigured")
		data['v_220671'] = check_interfaces("switchport mode access","switchport mode access is configured on all host facing ports","switchport mode access is missing from port(s)",1)
				
#region v_220672

		data['v_220672'] = check_trunks(totality['native_vlan_conf'],"all trunk ports are configured with the correct native vlan","the following trunk interfaces are missing the correct native vlan statement:")
		#if(totality['native_vlan_conf'] in info['config']):
		#	data['v_220672'] = (nf, f"{totality['native_vlan_conf']} is configured on device")
		#else: data['v_220672'] = ("Open", f"native vlan is not {totality['native_vlan']}")
#endregion

		data['v_220673'] = check_interfaces(f"switchport access vlan {totality['native_vlan']}",f"no ports are on vlan {totality['native_vlan']}",f"port(s) are on vlan {totality['native_vlan']}:",8)

	except Exception as e:
		print(e)

	return data

def ndm_check(info):
	#check_interfaces(interfaces,required,good,bad) requred: what you are looking for on the port, good: what the response should be if every port has requred
	#checks for required against every port
	#variable will be (OPEN/NF,FINDING_DETAILS)
	#format of final variable EX. v_220650
	data = {}
	nf = "NotAFinding"
	lines = info['config'].splitlines()
		
	try:
#region ssh checks the configuration of ssh, if any configuration does not match all is assumed to be bad

		if(totality['vty_part1'] in info['config'] and totality['vty_part2'] in info['config'] and any(option in info['config'] for option in totality['vty_part3'])): #looks to insure part1,part2, and wither of part3 is in the running config
			data['v_220518'] = (nf,"All of ssh configuration is correct(line con, line vty 0-97)")
		else:
			data['v_220518'] = ("Open","part of the ssh session configuration is misconfigured")
		data['v_220523'] = data['v_220518']
		data['v_220544'] = data['v_220518']
#endregion

#region logging archive, if any configuration does not match all is assumed to be bad
		data['v_220519'] = check_conf(info['config'],totality['logging_archive'],"logging is enabled","part off the logging config is missing")
		data['v_220520'] = data['v_220519']  #several checks are asking about these logging configurations 
		data['v_220521'] = data['v_220519']
		data['v_220522'] = data['v_220519']
		data['v_220530'] = data['v_220519']
		data['v_220545'] = data['v_220519']
		data['v_220559'] = data['v_220519']
		data['v_220561'] = data['v_220519']
		data['v_220566'] = data['v_220519']
		data['v_220526'] = data['v_220519']
#endregion

		data['v_220524'] = check_conf(info['config'],totality['logon_attempts'],f"{totality['logon_attempts']} is configured",f"{totality['logon_attempts']} is not configured")
		data['v_220525'] = check_conf(info['config'],totality['banner'],"Switch is configured for the Standard Mandatory DoD Notice and Consent Banner","consent banner is not configured \n or is configured incorrectly")
		data['v_220528'] = check_conf(info['config'],totality['service_timestamp'],"Switch is configured to include local time in logs.",f"{totality['service_timestamp']} is not configured")

#region v_220529 devides access-lists by name then looks for implicit deny at the end of "Extended IP access list Management"
		list_manage = []
		access_list = info['access-lists']
		index = access_list.find(totality['mngmt_access'])
		index = 35 + index
		access_list = access_list[index:].splitlines()
		for line in access_list:
			if (line.startswith("    ")):
				list_manage.append(line)
			else: break
		if any("deny ip any any" in line for line in list_manage):
			data['v_220529'] = (nf,f"{totality['mngmt_access']} contains deny ip any any")
		else: data['v_220529'] = ("Open",f"deny ip any any is not a part of {totality['mngmt_access']}")
#endregion

#region v_220531 looks for the word "persistent" in the configuration file
		good2 = "N/A"
		required2 = "persistent"
		bad2 = "persistent is in the config"
		if not required2 in info['config']:
			data['v_220531'] = ("Not_Applicable",good2)
		elif required2 in info['config']:
			data['v_220531'] = ("Open",bad2)
		data['v_220532'] = data['v_220531']
		data['v_220533'] = data['v_220531']
#endregion

#region v_220534 checks that unquired services are disabled, excludes ip http server intentionally, you may need to add it
		disabled_services = ["boot network", "boot server", "bootp server", "dns server", "ip identd", "ip finger", "ip rcmd rcp-enable", "ip rcmd rsh-enable", "service config", "service finger", "service tcp-small-servers", "service udp-small-servers", "service pad"] #,"ip http server"
		for service in disabled_services:
			if service not in totality['enabled services']:
				any_service_enabled = any(service in info['config'] for service in disabled_services)
		if not any_service_enabled:
			if ("no service call-home" in info['full_config']):
				data['v_220534'] = (nf, "All unrequired services are disabled")
			else:
				data['v_220534'] = ("Open", "service call-home is enabled")
		else:
			data['v_220534'] = ("Open", "A service is enabled")
#endregion

#region v_220535 checks for exacly one user on the switch to exist, user must be secret 8, change the username to your username
		
		usernamelines = [line for line in lines if line.startswith("username")]
		if (totality['username'] in info['config']):
			if (len(usernamelines) == 1):
				data['v_220535'] = (nf,"Exactly one local account exists on the switch.")
			else: 
				data['v_220535'] = ("Open","more than one account exists")
		else:
			data['v_220535'] = ("Open", "Local account is incorrect")
#endregion

#region v_220537 checks local password criteria	
		data['v_220537'] = check_conf(info['config'],totality['password_policy'],"all aaa common-criteria are configured","atleast one criteria is missing from the password criteria")
		data['v_220538'] = data['v_220537']
		data['v_220539'] = data['v_220537']
		data['v_220540'] = data['v_220537']
		data['v_220541'] = data['v_220537']
		data['v_220542'] = data['v_220537']
#endregion

		data['v_220543'] = check_conf(info['config'],"service password-encryption","service password-encryption is configured","service password-encryption is not configured")
		data['v_220547'] = check_conf(info['config'],totality['logging_buffer'],f"{totality['logging_buffer']} is configured","logging buffered 200000 informational is not configured")
		data['v_220548'] = check_conf(info['full_config'],totality['logging_trap'],f"{totality['logging_trap']} is configured","logging trap is not configured correctly")
			
#region v_220549 checks that atleast two lines exist in the configuration file that start with "ntp server"
		ntp_lines = [line for line in lines if line.startswith("ntp server")]
		if len(ntp_lines) <= 2:
			data['v_220549'] = (nf,f"atleast two ntp servers are configured \n {ntp_lines}")
		else:
			data['v_220549'] = ("Open", "ntp servers are not configured")
#endregion

#region checking users
		users = parse_users(info['user_conf']) #user config is grabbed from the device at the beginning
		user_bad = []
		user_good = []
		Nuser_GroupName = []

		for user, (auth_protocol, group_name) in totality['user_checks'].items():
			if user in users:
				lines = users[user]
				if any(auth_protocol in line for line in lines):
					if any(group_name in line for line in lines):
						user_good.append(user)
					else:
						Nuser_GroupName.append(user)
				else:
					user_bad.append(user)
			else:
				user_bad.append(user)

		if not user_bad:
			data['v_220552'] = (nf,f"all users are configured with SHA: {user_good}")
		else:
			data['v_220552'] = ("Open",f"user(s) are missing SHA configuration: {user_bad}\n users Group-name is configured incorrectly: {Nuser_GroupName}")

		user_bad = []
		user_good = []
		for user, lines in users.items():
			if (any(totality['privacy_protocol'] in line for line in lines)):
				user_good = [user]
			else:
				user_bad = [user]
		if not user_bad:
			data['v_220553'] = (nf,f"all users are configured with {totality['privacy_protocol']}: {user_good}")
		else:
			data['v_220553'] = ("Open",f"user(s) are missing {totality['privacy_protocol']} configuration: {user_bad}")
#endregion

		data['v_220554'] = check_conf(info['config'],totality['ntp_auth_key'],"NTP Authentication key uses SHA2.","ntp authentication does not use SHA2")
		data['v_220555'] = data['v_220554']
		data['v_220556'] = check_conf(info['config'],totality['ip_ssh_encryption'],f"{totality['ip_ssh_encryption']} is configured",f"{totality['ip_ssh_encryption']} is not configured")	
		data['v_220560'] = check_conf(info['config'],"""login on-failure log
login on-success log""","successful/unsuccessful logon attempts are configured for logging","successful/unsuccessful logon attempts are not configured to be logged")
			
		data['v_220565'] =check_conf(info['config'],totality['tacacs'],"PRI/SEC servers are configured for tacacs+","tacacs servers are not configured")
			
		data['v_220567'] = data['v_220531']

		
#region logging hosts
		logging_host = []
		for line in info['config'].splitlines():
			if "logging host" in line:
				logging_host.append(line)	
		if (len(logging_host) == 2):		#keep in mind this check looks for exactly 2
			data['v_220568'] = (nf,f"two logging hosts are configured \n {logging_host}")
		elif (len(logging_host) >= 3):
			data['v_220568'] = (nf,f"Three or more logging hosts are configured \n {logging_host}")
		else:
			data['v_220568'] = ("Open", "logging hosts are not configured")
#endregion
	
	except Exception as e:
		print(e)
		
	return data
