public class SlackWarrantyNotifier {

    @InvocableMethod(label='Send Slack Claim Notification' 
                     description='Posts warranty claim to Slack with Approve/Reject buttons')
    public static void sendClaimNotification(List<Id> claimIds) {
        if(claimIds == null || claimIds.isEmpty()) return;
        sendNotificationAsync(claimIds[0]);
    }

    @future(callout=true)
    public static void sendNotificationAsync(String claimId) {
         if (claimId == null) {
        System.debug('SlackWarrantyNotifier: claimId is null, aborting.');
        return;
        }
        // Fetch Slack config from Custom Metadata
        Slack_Config__mdt config = [
            SELECT Bot_Token__c, Channel_Id__c 
            FROM Slack_Config__mdt 
            WHERE DeveloperName = 'botChannel' 
            LIMIT 1
        ];

        if (config == null) {
        System.debug('SlackWarrantyNotifier: No Slack config found, aborting.');
        return;
        }

        // Fetch Claim (standard Automotive Cloud object)
        Claim claim = [
            SELECT Id, Name, Status,
                   Account.Name
            FROM Claim
            WHERE Id = :claimId
            LIMIT 1
        ];

        // Fetch ClaimItem — only available fields
        ClaimItem claimItem = null;
        List<ClaimItem> items = [
            SELECT Id, Name,
                   FaultDate,
                   AssetId,
                   VehicleId
            FROM ClaimItem
            WHERE ClaimId = :claimId
            LIMIT 1
        ];
        if(!items.isEmpty()) {
            claimItem = items[0];
        }

        // Build display strings safely
        // Build display strings safely — never use N/A as an ID
        String dealerName  = claim.Account != null 
                            ? claim.Account.Name : 'Not specified';

        String faultDate   = (claimItem != null && claimItem.FaultDate != null)
                            ? String.valueOf(claimItem.FaultDate) : 'Not specified';

        // For ID fields — just show last 6 chars or 'Not linked'
        // DO NOT assign 'N/A' to ID type fields
        String assetInfo   = (claimItem != null && claimItem.AssetId != null)
                            ? String.valueOf(claimItem.AssetId) : 'Not linked';

        String vehicleInfo = (claimItem != null && claimItem.VehicleId != null)
                            ? String.valueOf(claimItem.VehicleId) : 'Not linked';

        // Fixed: getOrgDomainUrl() for API v59+
        String sfBaseUrl = URL.getOrgDomainUrl().toExternalForm();
        String claimUrl  = sfBaseUrl + '/' + claimId;

        // Build Slack Block Kit message
        String messageBody = JSON.serialize(new Map<String, Object>{
            'channel' => config.Channel_Id__c,
            'text'    => 'New Warranty Claim: ' + claim.Name,
            'blocks'  => new List<Object>{

                // Header
                new Map<String, Object>{
                    'type' => 'header',
                    'text' => new Map<String, Object>{
                        'type' => 'plain_text',
                        'text' => 'New Warranty Claim: ' + claim.Name
                    }
                },

                // Claim details
                new Map<String, Object>{
                    'type' => 'section',
                    'fields' => new List<Object>{
                        new Map<String,Object>{
                            'type' => 'mrkdwn',
                            'text' => '*Dealer / Account:*\n' + dealerName
                        },
                        new Map<String,Object>{
                            'type' => 'mrkdwn',
                            'text' => '*Claim Status:*\n' + claim.Status
                        }
                    }
                },

                // ClaimItem details
                new Map<String, Object>{
                    'type' => 'section',
                    'fields' => new List<Object>{
                        new Map<String,Object>{
                            'type' => 'mrkdwn',
                            'text' => '*Fault Date:*\n' + faultDate
                        },
                        new Map<String,Object>{
                            'type' => 'mrkdwn',
                            'text' => '*Asset ID:*\n' + assetInfo
                        },
                        new Map<String,Object>{
                            'type' => 'mrkdwn',
                            'text' => '*Vehicle ID:*\n' + vehicleInfo
                        }
                    }
                },

                // Divider
                new Map<String, Object>{ 'type' => 'divider' },

                // Action buttons
                new Map<String, Object>{
                    'type'     => 'actions',
                    'block_id' => 'claim_actions',
                    'elements' => new List<Object>{
                        new Map<String,Object>{
                            'type'      => 'button',
                            'text'      => new Map<String,Object>{
                                'type' => 'plain_text',
                                'text' => 'Approve'
                            },
                            'style'     => 'primary',
                            'action_id' => 'approve_claim',
                            'value'     => claimId
                        },
                        new Map<String,Object>{
                            'type'      => 'button',
                            'text'      => new Map<String,Object>{
                                'type' => 'plain_text',
                                'text' => 'Reject'
                            },
                            'style'     => 'danger',
                            'action_id' => 'reject_claim',
                            'value'     => claimId
                        },
                        new Map<String,Object>{
                            'type'      => 'button',
                            'text'      => new Map<String,Object>{
                                'type' => 'plain_text',
                                'text' => 'View in Salesforce'
                            },
                            'url'       => claimUrl,
                            'action_id' => 'view_claim'
                        }
                    }
                }
            }
        });

        // POST to Slack
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://slack.com/api/chat.postMessage');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + config.Bot_Token__c);
        req.setBody(messageBody);
        req.setTimeout(10000);

        Http http = new Http();
        HttpResponse res = http.send(req);
        System.debug('Slack Status: ' + res.getStatusCode());
        System.debug('Slack Body: '   + res.getBody());
    }
}