import augury_api
import models

EP_TYPES = {"EP1":models.EP1, "EP2":models.EP2, "Canary_A":models.Canary_A}
NODE_TYPES = {"AHN2":models.AHN2, "CASSIA":models.Cassia, "MOXA":models.Moxa}


def api_create_node(node_type, uuid, version):
	node_class = NODE_TYPES[node_type]
	augury_api.nodes[uuid] = node_class(uuid, version)


def api_create_endpoint(ep_type, serial_number, battery, version, backlog, node_uuid):
	ep_class = EP_TYPES[ep_type]
	ep = ep_class(serial_number, battery, version, backlog, node_uuid)
	augury_api.nodes[node_uuid].add_endpoint(ep)
	augury_api.endpoints[serial_number] = ep


def api_drain_backlog(serial_number):
	ep = augury_api.endpoints[serial_number]
	ep.drain_backlog()


def api_trigger_dfu(serial_number, new_version):
	ep = augury_api.endpoints[serial_number]
	ep.start_dfu(new_version)


def api_poll_ota(uuid):
	node = augury_api.nodes[uuid]
	if node.ota_channel in augury_api.channels:
		node.apply_artifact(augury_api.channels[node.ota_channel])
		del augury_api.channels[node.ota_channel]


def api_reset():
	augury_api.nodes.clear()
	augury_api.endpoints.clear()
	augury_api.channels.clear()
