<?php
class POSController {
    private $db;

    public function __construct($database) {
        $this->db = $database;
    }

    public function createSale($data) {
        $query = "INSERT INTO sales (productId, branchId, quantity, totalAmount) VALUES (:productId, :branchId, :quantity, :totalAmount)";
        $stmt = $this->db->prepare($query);
        $stmt->bindParam(':productId', $data['productId']);
        $stmt->bindParam(':branchId', $data['branchId']);
        $stmt->bindParam(':quantity', $data['quantity']);
        $stmt->bindParam(':totalAmount', $data['totalAmount']);
        if ($stmt->execute()) {
            return json_encode(['status' => 'success', 'message' => 'Sale created successfully']);
        } else {
            return json_encode(['status' => 'error', 'message' => 'Failed to create sale']);
        }
    }

    public function getSales() {
        $query = "SELECT * FROM sales";
        $stmt = $this->db->prepare($query);
        $stmt->execute();
        $sales = $stmt->fetchAll(PDO::FETCH_ASSOC);
        return json_encode($sales);
    }
}
?>