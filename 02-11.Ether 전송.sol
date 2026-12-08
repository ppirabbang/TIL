// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// 세 가지 전송 방법 비교
// 방법	     가스 제한	    실패 시	    권장
// transfer	2,300	        revert	   ❌
// send	    2,300	        false 반환	❌
// call	    모든 가스	     false 반환	  ✅
// revert : 이전까지 실행 내용 취소하고 에러 내용 남기기, 안 쓴 가스만 환불 받음

//transfer
contract TransferExample {
  function sendViaTransfer(address payable to) external payable {
    // 2300 가스만 전달
    // 실패 시 자동 revert
    to.transfer(msg.value);
  }
}

contract Receiver {
  uint256 public count;

  receive() external payable {
    count++; //2300 가스만 보내는데 storage에 쓰면 20000가스 부터 사용
  }
}

error Callfail();
//call (권장)
contract CallExample {
  function sendViaCall(address payable to) external payable {
    //모든 가스 전달(또는 지정 가능)
    (bool success, ) = to.call{value:msg.value}("");
    if(!success) revert Callfail();
  }

  function sendWithGasLimit(address payable to) external payable {
    //가스 지정
    (bool success, ) = to.call{value:msg.value, gas:10000}("");
    require(success, "Call failed");
  }
}

// 안전한 이더 전송 패턴
// CEI 패턴
contract SafeWithdraw {
  mapping(address => uint256) public balances;

  function withdraw() external {
    uint256 amount = balances[msg.sender];

    // 1. checks
    require(amount > 0, "No balance");

    // 2. effects (상태 변경 먼저), 전액 인출이라 0으로 상태 변환
    balances[msg.sender] = 0;

    // 3. interaction (외부 호출을 마지막에)
    (bool success, ) = msg.sender.call{value:amount}("");
    require(success, "Transfer failed");
  }
}

//ReentrancyGuard 사용
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract SafeWithdrawWithGuard is ReentrancyGuard {
  mapping(address => uint256) public balances;

  // nonReentrant가 하는 일
  // 함수에 들어올 때 잠금을 걸고, 나갈 때 풉니다. 잠긴 상태에서 또 들어오려 하면 revert시킵니다. 그래서 공격자가 receive에서 withdraw를 다시 불러도, 이미 잠겨 있어서 두 번째 진입이 막힙니다. 이게 v3의 방어 두 번째 방법이에요.

  function withdraw() external nonReentrant {
    uint256 amount = balances[msg.sender];
    require(amount > 0, "No balance");

    balances[msg.sender] = 0;

    (bool success, ) = msg.sender.call{value:amount}("");
    require(success, "Tranfer failed");
  }
}

//Pull Payment 패턴
contract PullPayment{
  mapping(address => uint256) public pendingWithdrawals;

  // 내부 함수 : 출금 가능 금액 기록
  function _asyncTransfer(address to, uint256 amount) internal {
    pendingWithdrawals[to] += amount;
  }

  // 사용자가 직접 출금
  function withdrawPayments() external {
    uint256 amount = pendingWithdrawals[msg.sender];
    require(amount > 0, "Nothing to withdraw");

    pendingWithdrawals[msg.sender] = 0;

    (bool success, ) = msg.sender.call{value:amount}("");
    require(success, "Transfer failed");
  }
}

//receive()
contract ReceiveExample {
  event Received(address sender, uint256 amount);

  //msg.data가 비어있을 때 호출
  receive() external payable {
    emit Received(msg.sender, msg.value);
  }
}


//fallback()
contract FallbackExample {
  event FallbackCalled(address sender, uint256 amount, bytes data);

  //receive가 없거나 msg.data가 있을 때 호출
  fallback() external payable {
    emit FallbackCalled(msg.sender, msg.value, msg.data);
  }
}

// calldata(msg.data)가 비어 있나?
// ├─ 예 (ETH만, 데이터 없음)
// │   ├─ receive() 있음 → receive() 실행
// │   └─ receive() 없음 → fallback() 실행
// └─ 아니오 (데이터 있음)
//     ├─ 그 함수가 존재함 → 그 함수 실행
//     └─ 그 함수가 없음  → fallback() 실행

//컨트랙트에서 이더 받기
contract Wallet {
  address public owner;

  constructor() {
    owner = msg.sender;
  }

  //Ether 받기
  receive() external payable {}

  //잔액 확인
  function getBalance() external view returns (uint256) {
    return address(this).balance;
  }

  //출금
  function withdraw(uint256 amount) external {
    require(msg.sender == owner, "Not owner");
    require(address(this).balance >= amount, "Insufficient balance");

    (bool success, ) = owner.call{value:amount}("");
    require(success, "transfer failed");
  }

  //전체 출금
  function withdrawAll() external {
    require(msg.sender == owner, "Not owner");

    (bool success, ) = owner.call{value:address(this).balance}("");
    require(success, "Tranfser failed");
  }
}