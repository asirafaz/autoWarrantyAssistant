public class WarrantyDetails {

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

        @InvocableVariable
        public String warrantyIds;

        @InvocableVariable
        public String assetIds;

        @InvocableVariable
        public String assetIdsOnly;   // ✅ NEW FIELD

        @InvocableVariable
        public String endDates;

        @InvocableVariable
        public String coverageTypes;

        @InvocableVariable
        public String isExpiringSoon;

        @InvocableVariable
        public String daysRemaining;

        @InvocableVariable
        public String faultCode;
    }

    @InvocableMethod(
        label='Asset Warranty Details'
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
                WHERE ssot__AssetId__c       = :vehicleAsset.ssot__Id__c
                  AND ssot__WarrantyTermId__c LIKE :likePattern
                  AND ssot__StartDateTime__c <= :today
                  AND ssot__EndDateTime__c   >= :today
                ORDER BY ssot__StartDateTime__c DESC
            ];

            List<String> displayLines      = new List<String>();
            List<String> idList            = new List<String>();
            List<String> assetIdList       = new List<String>();
            List<String> assetIdOnlyList   = new List<String>(); // ✅ NEW LIST
            List<String> endDateList       = new List<String>();
            List<String> coverageList      = new List<String>();

            Boolean expiringSoon     = false;
            Long    minDaysRemaining = 999;

            for (ssot__AssetWarrantyTerm__dlm w : rawWarranties) {

                Long daysLeft = today.date().daysBetween(
                    w.ssot__EndDateTime__c.date()
                );

                String endDateStr = w.ssot__EndDateTime__c.format('yyyy-MM-dd');

                String coverageType = w.ssot__WarrantyType__c != null
                    ? w.ssot__WarrantyType__c
                    : 'Standard';

                displayLines.add(
                    'Warranty Number: ' + w.ssot__AssetWarrantyNumber__c +
                    ' | Warranty Term: ' + w.ssot__WarrantyTermId__c
                );

                idList.add(
                    w.ssot__AssetWarrantyNumber__c + '=' + w.ssot__Id__c
                );

                assetIdList.add(
                    w.ssot__AssetWarrantyNumber__c + '=' + w.ssot__AssetId__c
                );

                assetIdOnlyList.add(                 // ✅ ONLY ASSET ID
                    String.valueOf(w.ssot__AssetId__c)
                );

                endDateList.add(
                    w.ssot__AssetWarrantyNumber__c + '=' + endDateStr
                );

                coverageList.add(
                    w.ssot__AssetWarrantyNumber__c + '=' + coverageType
                );

                if (daysLeft < minDaysRemaining) {
                    minDaysRemaining = daysLeft;
                }

                if (daysLeft <= 90) {
                    expiringSoon = true;
                }
            }

            WarrantyResponse resp = new WarrantyResponse();
            resp.warranties     = String.join(displayLines, '\n');
            resp.warrantyIds    = String.join(idList, ',');
            resp.assetIds       = String.join(assetIdList, ',');
            resp.assetIdsOnly   = String.join(assetIdOnlyList, ','); // ✅ SET FIELD
            resp.endDates       = String.join(endDateList, ',');
            resp.coverageTypes  = String.join(coverageList, ',');
            resp.isExpiringSoon = expiringSoon ? 'yes' : 'no';
            resp.daysRemaining  = rawWarranties.isEmpty()
                                  ? '0'
                                  : String.valueOf(minDaysRemaining);
            resp.faultCode      = req.faultCode != null
                                  ? req.faultCode
                                  : 'NA';

            responses.add(resp);
            System.debug('Responses: ' + responses);
        }

        return responses;
    }
}