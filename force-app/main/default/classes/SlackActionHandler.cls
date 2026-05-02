@RestResource(urlMapping='/slack/action')
global without sharing class SlackActionHandler {

    @HttpGet
    global static void handleGet() {
        RestResponse res = RestContext.response;
        res.statusCode   = 200;
        res.addHeader('Content-Type', 'application/json');
        res.responseBody = Blob.valueOf('{"status":"ok"}');
    }

    @HttpPost
    global static void handleAction() {

        RestRequest  req = RestContext.request;
        RestResponse res = RestContext.response;

        res.addHeader('Content-Type', 'application/json');

        try {
            System.debug('HTTP Method: '  + req.httpMethod);
            System.debug('Content-Type: ' + req.headers.get('Content-Type'));
            System.debug('Params: '       + req.params);

            String jsonPayload = '';

            // ── Try reading from params first (Slack sends payload= as form param) ──
            String paramPayload = req.params.get('payload');
            System.debug('Param payload: ' + paramPayload);

            if (String.isNotBlank(paramPayload)) {
                // Already decoded when read from params
                jsonPayload = paramPayload;
                System.debug('Got payload from params');

            } else {
                // Fallback — try reading from body
                String body = req.requestBody != null
                              ? req.requestBody.toString() : '';
                System.debug('Body: ' + body);

                if (String.isNotBlank(body)) {
                    if (body.contains('url_verification')) {
                        Map<String, Object> v =
                            (Map<String, Object>) JSON.deserializeUntyped(body);
                        String challenge = (String) v.get('challenge');
                        res.statusCode   = 200;
                        res.responseBody = Blob.valueOf(
                            '{"challenge":"' + challenge + '"}'
                        );
                        return;
                    }
                    if (body.startsWith('payload=')) {
                        jsonPayload = EncodingUtil.urlDecode(
                            body.substringAfter('payload='), 'UTF-8'
                        );
                    } else {
                        jsonPayload = body;
                    }
                }
            }

            if (String.isBlank(jsonPayload)) {
                System.debug('No payload found anywhere — returning 200');
                res.statusCode   = 200;
                res.responseBody = Blob.valueOf('{}');
                return;
            }

            System.debug('Final jsonPayload: ' + jsonPayload);

            Map<String, Object> payload =
                (Map<String, Object>) JSON.deserializeUntyped(jsonPayload);

            String payloadType = (String) payload.get('type');
            System.debug('Payload type: ' + payloadType);

            if (payloadType == 'block_actions') {

                List<Object> actions       = (List<Object>) payload.get('actions');
                Map<String, Object> action = (Map<String, Object>) actions[0];

                String actionId = (String) action.get('action_id');
                String claimId  = (String) action.get('value');

                System.debug('ActionId: ' + actionId);
                System.debug('ClaimId: '  + claimId);

                if (String.isBlank(claimId) || claimId == 'N/A') {
                    System.debug('Invalid claimId — aborting');
                    res.statusCode   = 200;
                    res.responseBody = Blob.valueOf('{}');
                    return;
                }

                if (actionId == 'approve_claim' || actionId == 'reject_claim') {

                    String newStatus = actionId == 'approve_claim'
                                       ? 'Approved' : 'Rejected';

                    String result = ClaimStatusUpdater.updateStatus(
                        claimId, newStatus
                    );
                    System.debug('Update result: ' + result);

                    updateSlackMessage(jsonPayload, newStatus);
                }
            }

            res.statusCode   = 200;
            res.responseBody = Blob.valueOf('{}');

        } catch (Exception e) {
            System.debug('ERROR: '  + e.getMessage());
            System.debug('TRACE: '  + e.getStackTraceString());
            res.statusCode   = 200;
            res.responseBody = Blob.valueOf('{}');
        }
    }

    @future(callout=true)
public static void updateSlackMessage(String jsonPayload, String decision) {
    try {
        Map<String, Object> payload =
            (Map<String, Object>) JSON.deserializeUntyped(jsonPayload);

        Map<String, Object> container =
            (Map<String, Object>) payload.get('container');

        String messageTs = (String) container.get('message_ts');
        String channelId = (String) container.get('channel_id');

        if (String.isBlank(messageTs) || String.isBlank(channelId)) {
            System.debug('Missing messageTs or channelId');
            return;
        }

        // Extract original claim details from the message
        Map<String, Object> originalMsg =
            (Map<String, Object>) payload.get('message');
        List<Object> originalBlocks =
            originalMsg != null ? (List<Object>) originalMsg.get('blocks') : null;

        Slack_Config__mdt config = [
            SELECT Bot_Token__c
            FROM Slack_Config__mdt
            WHERE DeveloperName = 'botChannel'
            LIMIT 1
        ];

        String icon  = decision == 'Approved' ? ':white_check_mark:' : ':x:';
        String color = decision == 'Approved' ? '#22c55e' : '#ef4444';

        // Get approver name from payload
        Map<String, Object> userMap = (Map<String, Object>) payload.get('user');
        String approverName = userMap != null
                              ? (String) userMap.get('name') : 'Approver';

        String timestamp = String.valueOf(System.now().format(
            'MMM dd, yyyy HH:mm', 'GMT'
        ));

        // Build updated blocks — keep original claim info, replace buttons
        List<Object> newBlocks = new List<Object>();

        // Add original blocks except the last one (actions/buttons block)
        if (originalBlocks != null && originalBlocks.size() > 1) {
            for (Integer i = 0; i < originalBlocks.size() - 1; i++) {
                newBlocks.add(originalBlocks[i]);
            }
        }

        // Add divider
        newBlocks.add(new Map<String, Object>{
            'type' => 'divider'
        });

        // Replace buttons with decision banner
        newBlocks.add(new Map<String, Object>{
            'type' => 'section',
            'text' => new Map<String, Object>{
                'type' => 'mrkdwn',
                'text' => icon + '  *' + decision + '* by '
                          + approverName + '  ·  ' + timestamp
            }
        });

        // Build update request
        Map<String, Object> updateBody = new Map<String, Object>{
            'channel' => channelId,
            'ts'      => messageTs,
            'text'    => icon + ' Claim ' + decision,
            'blocks'  => newBlocks
        };

        HttpRequest httpReq = new HttpRequest();
        httpReq.setEndpoint('https://slack.com/api/chat.update');
        httpReq.setMethod('POST');
        httpReq.setHeader('Content-Type', 'application/json');
        httpReq.setHeader('Authorization', 'Bearer ' + config.Bot_Token__c);
        httpReq.setBody(JSON.serialize(updateBody));
        httpReq.setTimeout(10000);

        HttpResponse httpRes = new Http().send(httpReq);
        System.debug('Slack update status: ' + httpRes.getStatusCode());
        System.debug('Slack update body: '   + httpRes.getBody());

    } catch (Exception e) {
        System.debug('updateSlackMessage error: ' + e.getMessage());
    }
}
}