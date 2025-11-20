<?php
/**
 * Migration Script: Add purchased_quantity column
 * Run this script once to add the purchased_quantity field to license_purchases table
 */

require_once __DIR__ . '/config/database.php';

header('Content-Type: application/json; charset=UTF-8');

try {
    $database = new Database();
    $conn = $database->getConnection();
    
    echo json_encode(['status' => 'starting', 'message' => 'Starting migration...']) . "\n";
    
    // Check if column already exists
    $checkColumnSql = "SHOW COLUMNS FROM license_purchases LIKE 'purchased_quantity'";
    $stmt = $conn->query($checkColumnSql);
    
    if ($stmt->rowCount() > 0) {
        echo json_encode(['status' => 'skipped', 'message' => 'Column purchased_quantity already exists. Migration skipped.']) . "\n";
        exit(0);
    }
    
    // Add the purchased_quantity column
    $alterTableSql = "ALTER TABLE license_purchases 
                      ADD COLUMN purchased_quantity INT NOT NULL DEFAULT 1 AFTER quantity";
    $conn->exec($alterTableSql);
    echo json_encode(['status' => 'success', 'message' => 'Column purchased_quantity added successfully.']) . "\n";
    
    // Update existing records to set purchased_quantity = quantity
    $updateSql = "UPDATE license_purchases SET purchased_quantity = quantity";
    $conn->exec($updateSql);
    echo json_encode(['status' => 'success', 'message' => 'Existing records updated with purchased_quantity.']) . "\n";
    
    // Add index for better performance
    $indexSql = "ALTER TABLE license_purchases 
                 ADD INDEX idx_license_purchases_purchased_qty (purchased_quantity)";
    $conn->exec($indexSql);
    echo json_encode(['status' => 'success', 'message' => 'Index added for purchased_quantity.']) . "\n";
    
    // Verify the migration
    $verifySql = "SELECT id, tool_name, quantity, purchased_quantity, created_at 
                  FROM license_purchases LIMIT 5";
    $stmt = $conn->query($verifySql);
    $results = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo json_encode([
        'status' => 'completed',
        'message' => 'Migration completed successfully!',
        'sample_data' => $results
    ], JSON_PRETTY_PRINT) . "\n";
    
} catch (PDOException $e) {
    echo json_encode([
        'status' => 'error',
        'message' => 'Migration failed: ' . $e->getMessage()
    ]) . "\n";
    exit(1);
}
