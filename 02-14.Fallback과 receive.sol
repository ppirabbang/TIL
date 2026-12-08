// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

//컨트랙트가 eth를 받으려면 receive() 또는 fallback() 함수가 필요

// 함수	       호출 조건	                    msg.data	  payable
// receive()	 calldata 없이 ETH 전송	       비어있음	     필수
// fallback()	매칭 함수 없거나 calldata 있음	 있을 수 있음	 선택


//receive() 함수
contract ReceiveExample {
  event Received(address indexed sender, uint256 amount);

  //eth 받을 때 호출 (calldata가 비어있을 때)
  receive() external payable {
    emit Received(msg.sender, msg.value);
  }

  function getBalance() external view returns (uint256) {
    return address(this).balance;
  }
}

//fallback() 함수
contract FallbackExample {
  event FallbackCalled(address indexed sender, uint256 amount, bytes data);

  //receive가 없거나 calldata가 있을 때 호출
  fallback() external payable {
    emit FallbackCalled(msg.sender, msg.value, msg.data);
  }
}

contract Wallet {
  event Received(address indexed from, uint256 amount);
  event FallbackReceived(address indexed from, uint256 amount, bytes data);

  address public owner;

  constructor() {
    owner = msg.sender;
  }

  //순수 eth 전송
  receive() external payable {
    emit Received(msg.sender, msg.value);
  }

  //알 수 없는 함수 호출 + eth
  fallback() external payable {
    emit FallbackReceived(msg.sender, msg.value, msg.data);
  }

  function withdraw() external {
    require(msg.sender == owner, "Not owner");
    (bool success, ) = owner.call{value:address(this).balance}("");
    require(success, "Transfer failed");
  }
}

contract Proxy {
  address public implementation;

  constructor(address _implementation) {
    implementation = _implementation;
  }

  //모든 호출을 implementation으로 위임
  fallback() external payable {
    address impl = implementation;
    assembly{
      calldatacopy(0,0,calldatasize())

      let result := delegatecall(gas(), impl, 0, calldatasize(),0,0)

      returndatacopy(0,0,returndatasize())

      switch result
      case 0 { revert(0, returndatasize()) }
      default { return(0, returndatasize()) }
    }
  }
  receive() external payable{}
}

// receive() 가 없으면 이더가 들어올 때 항상 revert
// fallback() external { revert("No ETH accepted ")}

