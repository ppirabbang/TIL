// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract Caller {
  event Response(bool success, bytes data);

  // 다른 컨트랙트 함수 호출
  function callSetX(address target, uint256 x) external {
    (bool success, bytes memory data) = target.call(
      abi.encodeWithSignature("setX(uint256)",x)
    );

    emit Response(success, data);
    require(success, "Call failed");
  }

  //eth와 함께 호출
  function callWithEther(address target) external payable {
    (bool success, ) = target.call{value:msg.value}(
      //이건 "deposit()"이라는 함수 시그니처 문자열을 받아서, 그걸 호출하는 데 필요한 calldata(앞 4바이트 selector)를 만들어줍니다
      abi.encodeWithSignature("deposit()")
    );
    require(success, "Call failed");
  }

  // 가스 제한 + ETH
  function callWithGasLimit(address target) external payable {
    (bool success, ) = target.call{value:msg.value, gas:50000}(
      abi.encodeWithSignature("deposio()")
    );
    require(success, "Call failed");
  }
}

contract Target {
  uint256 public x;

  function setX(uint256 _x) external {
    x = _x;
  }

  function deposit() external payable {}
}

//반환값 디코딩
contract CallWithReturn {
  
  function getBalance(address token, address account) external returns (uint256) {
    (bool success, bytes memory data) = token.call(
      abi.encodeWithSignature("balanceOf(address)", account)
    );

    require(success, "Call failed");

    //반환값 디코딩
    return abi.decode(data, (uint256));
  }

  function getReserves(address pair) external returns (uint112, uint112, uint32) {
    (bool success, bytes memory data) = pair.call(
      abi.encodeWithSignature("getReserves()")
    );

    require(success, "Call failed");

    return abi.decode(data, (uint112, uint112, uint32));
  }
}

// bytes랑 string 차이

// 둘 다 길이가 가변인 바이트 배열입니다. 속은 비슷한데 용도와 할 수 있는 게 다릅니다.

// 	       bytes	                    string
// 용도	   임의의 이진 데이터 (아무거나)	텍스트(사람이 읽는 글자,UTF-8)
// 인덱싱   x[0]	됨	                 안 됨
// .length	됨	                      안 됨
// 예	     해시, 인코딩된 데이터, calldata	이름, 메시지

contract Implementation {
  uint256 public num;
  address public sender;
  uint256 public value;

  function setVars(uint256 _num) external payable {
    num = _num;
    sender = msg.sender;
    value = msg.value;
  }
}

contract Proxy {
  uint256 public num;
  address public sender;
  uint256 public value;

  function setVArs(address impl, uint256 _num) external payable {
    // Implementation의 코드를 실행하지만 storage는 proxy의 것을 사용
    (bool success, ) = impl.delegatecall(
      abi.encodeWithSignature("setVars(uint256)", _num)
    );
    require(success, "Delegatecall failed");
  }
}

// Proxy.setVars(Implementation주소, 123) 호출 시:

// ┌─────────────────────────────────────────────────────┐
// │                    Proxy Contract                   │
// ├─────────────────────────────────────────────────────┤
// │  num = 123          (Implementation 코드가 변경)    │
// │  sender = EOA주소   (원래 호출자 유지)              │
// │  value = msg.value  (원래 값 유지)                  │
// └─────────────────────────────────────────────────────┘

// Implementation Contract의 storage는 변경되지 않음!

contract SimpleProxy {
  address public implementation;
  address public admin;

  constructor(address _implementation) {
    implementation = _implementation;
    admin = msg.sender;
  }

  function upgrade(address newImplementation) external {
    require(msg.sender == admin, "Not admin");
    implementation = newImplementation;
  }

  // 모든 호출을 implementation으로 위임
  fallback() external payable {
    _delegate(implementation);
  }

  receive() external payable {
    _delegate(implementation);
  }

  function _delegate(address impl) internal {
    assembly {
      // 전체 calldata 복사
      calldatacopy(0, 0, calldatasize())

      // delegatecall 실행
      let result := delegatecall(gas(), impl, 0, calldatasize(), 0, 0)

      // 반환 데이터 복사
      returndatacopy(0, 0, returndatasize())

      switch result
      case 0 {
        // 실패 시 revert
        revert(0, returndatasize())
      }
      default {
        // 성공 시 반환
        return(0, returndatasize())
      }
    }
  }
}

//staticCall
contract StaticCaller {
  //읽기 전용 호출 (상태 변경 불가)
  function staticCall(address target, bytes memory data) external view returns (bytes memory) {
    (bool success, bytes memory result) = target.staticcall(data);
    require(success, "Static call failed");
    return result;
  }

  //잔액 조회 예시
  function getBalance(address token, address account) external view returns (uint256) {
    (bool success, bytes memory data) = token.staticcall(
      abi.encodeWithSignature("balanceOf(address)", account)
    );
  }
  require(success, "Query failed");
  return abi.decode(data, (uint256));
}

// ❌ 위험: storage layout 불일치
contract ProxyBad {
    address public implementation;  // slot 0
    address public admin;           // slot 1
}

contract ImplementationBad {
    uint256 public value;  // slot 0 - implementation과 충돌!
}

// ✅ 안전: storage layout 일치
contract ProxyGood {
    uint256 public value;           // slot 0
    address public implementation;  // slot 1
}

contract ImplementationGood {
    uint256 public value;           // slot 0 - 일치!
}

// ❌ 위험: 누구나 초기화 가능
contract VulnerableImpl {
    address public owner;

    function initialize(address _owner) external {
        owner = _owner;
    }
}

// ✅ 안전: 초기화 1회만
contract SafeImpl {
    address public owner;
    bool private initialized;

    function initialize(address _owner) external {
        require(!initialized, "Already initialized");
        initialized = true;
        owner = _owner;
    }
}

// ❌ 위험: 반환값 무시
function unsafeCall(address target, bytes memory data) external {
    target.call(data);  // 실패해도 계속 진행
}

// ✅ 안전: 반환값 체크
function safeCall(address target, bytes memory data) external {
    (bool success, ) = target.call(data);
    require(success, "Call failed");
}
