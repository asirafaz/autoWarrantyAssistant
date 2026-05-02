public without sharing class ClaimStatusUpdater {

    public static String updateStatus(String claimId, String newStatus) {
        try {
            if (String.isBlank(claimId)) {
                return 'Error: blank claimId';
            }

            // Run SOQL in system context — bypasses Guest User restrictions
            List<Claim> claims = [
                SELECT Id, Status
                FROM Claim
                WHERE Id = :claimId
                LIMIT 1
            ];

            if (claims.isEmpty()) {
                return 'Error: Claim not found for Id ' + claimId;
            }

            claims[0].Status = newStatus;
            update claims[0];

            return 'Success: Claim updated to ' + newStatus;

        } catch (Exception e) {
            return 'Error: ' + e.getMessage();
        }
    }
}