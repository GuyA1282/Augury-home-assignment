*** Settings ***
Library       ../augury_api.py
Library       ../test_hooks.py
Test Setup    Api Reset

*** Variables ***
${RETRIES}     3x
${INTERVAL}    1s

*** Test Cases ***
OTA Happy Flow
    Given A Node At Version    MOXA    MOXA_X    ${33}
    When Artifact Is Posted To The Node Channel    MOXA_X    moxa_34.swu
    Then The Node Version Should Become    MOXA_X    ${34}
    And The Node Should Have No Error    MOXA_X

Bad Firmware OTA Is Rejected
    Given A Node At Version    CASSIA    CASSIA_X    ${33}
    When Artifact Is Posted To The Node Channel    CASSIA_X    moxa_34.swu
    Then The Node Should Report An Error    CASSIA_X
    And The Node Version Should Be    CASSIA_X    ${33}

DFU Waits For Backlog To Drain
    Given A Node At Version    MOXA    MOXA_X    ${33}
    And An Endpoint    EP1    EP1_001    ${3000}    ${33}    ${5}    MOXA_X
    When DFU Is Triggered    EP1_001    ${34}
    Then The Endpoint Version Should Be    EP1_001    ${33}
    And The Endpoint Error Should Mention    EP1_001    backlog
    When The Backlog Is Drained    EP1_001
    And DFU Is Triggered    EP1_001    ${34}
    Then The Endpoint Version Should Be    EP1_001    ${34}
    And The Endpoint Should Have No Error    EP1_001

DFU Is Deferred On Low Battery
    Given A Node At Version    MOXA    MOXA_X    ${33}
    And An Endpoint    Canary_A    CAN_001    ${3500}    ${33}    ${0}    MOXA_X
    When DFU Is Triggered    CAN_001    ${34}
    Then The Endpoint Version Should Be    CAN_001    ${33}
    And The Endpoint Error Should Mention    CAN_001    battery

DFU Reports Both Reasons When Backlog And Battery Block It
    Given A Node At Version    MOXA    MOXA_X    ${33}
    And An Endpoint    EP1    EP1_001    ${1000}    ${33}    ${5}    MOXA_X
    When DFU Is Triggered    EP1_001    ${34}
    Then The Endpoint Version Should Be    EP1_001    ${33}
    And The Endpoint Error Should Mention    EP1_001    backlog
    And The Endpoint Error Should Mention    EP1_001    battery

Post To Unknown Channel Is Rejected
    ${status}=    Api Post Version To Ota Channel    OTA_UNKNOWN    moxa_34.swu
    Should Be Equal As Integers    ${status}    400

DFU Battery Threshold Is Enforced Per Endpoint Type
    [Template]    Only The Endpoint At The Battery Threshold Updates
    EP1         ${2500}
    EP2         ${2500}
    Canary_A    ${3600}

OTA Artifact Matching Is Case-Insensitive
    [Template]    An Artifact Updates The Moxa Node
    MOXA_34.swu
    Moxa_34.swu
    moxa_34.swu

Clearing The Channel Cancels A Pending OTA
    Given A Node At Version    MOXA    MOXA_X    ${33}
    And Artifact Is Posted To The Node Channel    MOXA_X    moxa_34.swu
    When Clearing The Artifact From The Node Channel Returns    MOXA_X    moxa_34.swu    ${200}
    And Api Poll Ota    MOXA_X
    Then The Node Version Should Be    MOXA_X    ${33}

Clearing A Different Artifact Keeps The Pending OTA
    Given A Node At Version    MOXA    MOXA_X    ${33}
    And Artifact Is Posted To The Node Channel    MOXA_X    moxa_34.swu
    When Clearing The Artifact From The Node Channel Returns    MOXA_X    moxa_35.swu    ${400}
    Then The Node Version Should Become    MOXA_X    ${34}

Clearing An Empty Channel Is Rejected
    Given A Node At Version    MOXA    MOXA_X    ${33}
    Then Clearing The Artifact From The Node Channel Returns    MOXA_X    moxa_34.swu    ${400}

DFU On One Endpoint Leaves The Others Unchanged
    Given A Node With All Endpoint Types    MOXA_X
    When DFU Is Triggered    CAN_001    ${34}
    Then The Endpoint Version Should Be    CAN_001    ${34}
    And The Endpoint Version Should Be    EP1_001    ${33}
    And The Endpoint Version Should Be    EP2_001    ${33}

*** Keywords ***
A Node At Version
    [Arguments]    ${type}    ${uuid}    ${version}
    Api Create Node    ${type}    ${uuid}    ${version}

An Endpoint
    [Arguments]    ${type}    ${serial}    ${battery}    ${version}    ${backlog}    ${node_uuid}
    Api Create Endpoint    ${type}    ${serial}    ${battery}    ${version}    ${backlog}    ${node_uuid}

Artifact Is Posted To The Node Channel
    [Arguments]    ${uuid}    ${artifact}
    ${node}=    Api Get Node By Uuid    ${uuid}
    ${status}=    Api Post Version To Ota Channel    ${node}[ota_channel]    ${artifact}
    Should Be Equal As Integers    ${status}    200

The Node Version Should Be
    [Arguments]    ${uuid}    ${expected}
    ${node}=    Api Get Node By Uuid    ${uuid}
    Should Be Equal    ${node}[version]    ${expected}

The Node Version Should Become
    [Arguments]    ${uuid}    ${expected}
    Wait Until Keyword Succeeds    ${RETRIES}    ${INTERVAL}    Poll And Check Version    ${uuid}    ${expected}

Poll And Check Version
    [Arguments]    ${uuid}    ${expected}
    Api Poll Ota    ${uuid}
    The Node Version Should Be    ${uuid}    ${expected}

The Node Should Report An Error
    [Arguments]    ${uuid}
    Wait Until Keyword Succeeds    ${RETRIES}    ${INTERVAL}    Poll And Check Error    ${uuid}

Poll And Check Error
    [Arguments]    ${uuid}
    Api Poll Ota    ${uuid}
    ${node}=    Api Get Node By Uuid    ${uuid}
    Should Not Be Empty    ${node}[last_error]

The Node Should Have No Error
    [Arguments]    ${uuid}
    ${node}=    Api Get Node By Uuid    ${uuid}
    Should Be Empty    ${node}[last_error]

DFU Is Triggered
    [Arguments]    ${serial}    ${version}
    Api Trigger Dfu    ${serial}    ${version}

The Backlog Is Drained
    [Arguments]    ${serial}
    Api Drain Backlog    ${serial}

The Endpoint Version Should Be
    [Arguments]    ${serial}    ${expected}
    ${ep}=    Api Get Endpoint By Serial    ${serial}
    Should Be Equal    ${ep}[version]    ${expected}

Clearing The Artifact From The Node Channel Returns
    [Arguments]    ${uuid}    ${artifact}    ${expected_status}
    ${node}=    Api Get Node By Uuid    ${uuid}
    ${status}=    Api Clear Ota Channel    ${node}[ota_channel]    ${artifact}
    Should Be Equal As Integers    ${status}    ${expected_status}

Only The Endpoint At The Battery Threshold Updates
    [Arguments]    ${type}    ${threshold}
    Api Reset
    ${below}=    Evaluate    ${threshold} - 1
    Given A Node At Version    MOXA    MOXA_X    ${33}
    And An Endpoint    ${type}    EP_AT    ${threshold}    ${33}    ${0}    MOXA_X
    And An Endpoint    ${type}    EP_BELOW    ${below}    ${33}    ${0}    MOXA_X
    When DFU Is Triggered    EP_AT    ${34}
    And DFU Is Triggered    EP_BELOW    ${34}
    Then The Endpoint Version Should Be    EP_AT    ${34}
    And The Endpoint Version Should Be    EP_BELOW    ${33}

An Artifact Updates The Moxa Node
    [Arguments]    ${artifact}
    Api Reset
    Given A Node At Version    MOXA    MOXA_X    ${33}
    When Artifact Is Posted To The Node Channel    MOXA_X    ${artifact}
    Then The Node Version Should Become    MOXA_X    ${34}

The Endpoint Error Should Mention
    [Arguments]    ${serial}    ${text}
    ${ep}=    Api Get Endpoint By Serial    ${serial}
    Should Contain    ${ep}[last_error]    ${text}

The Endpoint Should Have No Error
    [Arguments]    ${serial}
    ${ep}=    Api Get Endpoint By Serial    ${serial}
    Should Be Empty    ${ep}[last_error]

A Node With All Endpoint Types
    [Arguments]    ${uuid}
    A Node At Version    MOXA    ${uuid}    ${33}
    An Endpoint    EP1    EP1_001    ${3000}    ${33}    ${0}    ${uuid}
    An Endpoint    EP2    EP2_001    ${3000}    ${33}    ${0}    ${uuid}
    An Endpoint    Canary_A    CAN_001    ${3700}    ${33}    ${0}    ${uuid}
    ${node}=    Api Get Node By Uuid    ${uuid}
    Length Should Be    ${node}[endpoints]    3
