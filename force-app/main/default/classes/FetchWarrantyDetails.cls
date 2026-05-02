public class FetchWarrantyDetails {

    public class WarrantyRequest {
        @InvocableVariable(required=true)
        public String vehicleId;
        @InvocableVariable(required=true)
        public String claimReason;
        @InvocableVariable(required=false)
        public String faultCode;
    }

    public class WarrantyResponse {
        @InvocableVariable
        public String warranties;
    }

    @InvocableMethod(
        label='Fetch Asset Warranty Terms'
        description='Fetch asset warranty terms for a vehicle based on claim reason'
    )
    public static List<WarrantyResponse> getAssetWarrantiesInvocable(
        List<WarrantyRequest> requests
    ) {
        List<WarrantyResponse> responses = new List<WarrantyResponse>();

        for (WarrantyRequest req : requests) {
            if (req.vehicleId == null || String.isBlank(req.claimReason)) {
                continue;
            }

            ssot__Asset__dlm vehicleAsset = [
                SELECT ssot__Id__c,
                       ssot__Name__c
                FROM ssot__Asset__dlm
                WHERE ssot__VehicleId__c = :req.vehicleId
                LIMIT 1
            ];

            System.debug('Asset: ' + vehicleAsset);

            String likePattern = '%' + req.claimReason + '%';
            DateTime today = DateTime.now();

            List<ssot__AssetWarrantyTerm__dlm> rawWarranties = [
                SELECT ssot__Id__c,
                       ssot__WarrantyTermId__c,
                       ssot__AssetWarrantyNumber__c,
                       ssot__AssetId__c,
                       ssot__StartDateTime__c,
                       ssot__EndDateTime__c,
                       ssot__WarrantyType__c
                FROM ssot__AssetWarrantyTerm__dlm
                WHERE ssot__AssetId__c         = :vehicleAsset.ssot__Id__c
                  AND ssot__WarrantyTermId__c   LIKE :likePattern
                  AND ssot__StartDateTime__c    <= :today
                  AND ssot__EndDateTime__c      >= :today
                ORDER BY ssot__StartDateTime__c DESC
            ];

            List<String> displayLines = new List<String>();
            List<Warranty_Active_Detail__c> activeDetails = new List<Warranty_Active_Detail__c>();

            String capturedFaultCode = req.faultCode != null ? req.faultCode : 'NA';

            for (ssot__AssetWarrantyTerm__dlm w : rawWarranties) {

                Long daysLeft = today.date().daysBetween(
                    w.ssot__EndDateTime__c.date()
                );

                String endDateStr = w.ssot__EndDateTime__c
                    .format('yyyy-MM-dd');

                String coverageType = w.ssot__WarrantyType__c != null
                    ? w.ssot__WarrantyType__c
                    : 'Standard';

                displayLines.add(
                    'Warranty Number: ' + w.ssot__AssetWarrantyNumber__c +
                    ' | Warranty Term: ' + w.ssot__WarrantyTermId__c
                );

                activeDetails.add(new Warranty_Active_Detail__c(
                    Warranty_Number__c  = w.ssot__AssetWarrantyNumber__c,
                    Warranty_Id__c      = w.ssot__Id__c,
                    End_Date__c         = endDateStr,
                    Coverage_Type__c    = coverageType,
                    Asset_Id__c         = w.ssot__AssetId__c,
                    Is_Expiring_Soon__c = daysLeft <= 90 ? 'yes' : 'no',
                    Days_Remaining__c   = String.valueOf(daysLeft),
                    Vehicle_Id__c       = req.vehicleId,
                    Claim_Reason__c     = req.claimReason,
                    Fault_Code__c       = capturedFaultCode
                ));
            }

            if (!activeDetails.isEmpty()) {
                try {
                    insert activeDetails;
                } catch(Exception e) {
                    System.debug('Warranty_Active_Detail__c insert failed: ' + e.getMessage());
                }
            }

            WarrantyResponse resp = new WarrantyResponse();
            resp.warranties       = String.join(displayLines, '\n');
            responses.add(resp);

            System.debug('Responses: ' + responses);
        }

        return responses;
    }
}