# The fake AuguryAPI: the four functions the assignment defines, plus the state they work on.
# Helpers that only the tests use (creating Nodes and Endpoints, polling, DFU, reset)
# live in test_hooks.py, which works on the same dictionaries.

nodes = {}  # a dict to save all nodes (uuid : Node object)
endpoints = {}  # a dict to save all EPs (serial : EP object)
channels = {}  # a dict to save all the channels (channel name : artifact file name)


def api_get_endpoint_by_serial(serial_number):
	ep = endpoints[serial_number]
	return {
		"serial_number":ep.serial_number,
		"battery":ep.battery,
		"hardware_type":ep.hardware_type,
		"uuid":ep.node_uuid,
		"version":ep.version,
		"backlog":ep.backlog,
		"last_error":ep.last_error,
	}


def api_get_node_by_uuid(uuid):
	node = nodes[uuid]
	return {
		"uuid":node.uuid,
		"ota_channel":node.ota_channel,
		"version":node.version,
		"endpoints":[e.serial_number for e in node.endpoints],
		"last_error":node.last_error,
	}


def api_post_version_to_ota_channel(ota_channel, version_artifact):
	known_channels = [node.ota_channel for node in nodes.values()]
	if ota_channel not in known_channels:
		return 400
	channels[ota_channel] = version_artifact
	return 200


def api_clear_ota_channel(ota_channel, version_artifact):
	if ota_channel in channels and channels[ota_channel] == version_artifact:
		del channels[ota_channel]
		return 200
	else:
		return 400
